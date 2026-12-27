#!/usr/bin/env perl

use warnings;
use strict;

use lib '/opt/csw/share/perl/csw';

eval {
    require RRDp;
};

if ($@) {
    die "ERROR: failed to load RRD library: $@\n";
}

use Getopt::Long;
use HMS::Schema;
use HMS::Utils;
use Sun::Solaris::Kstat;

sub usage {
    die "usage: $0 -d|--dir <RRD database directory>\n"
};

my $rrd_dir = undef;
GetOptions (
    "dir|d=s" => \$rrd_dir,
) or usage();

if (!$rrd_dir) {
    usage();
}

my $kstat = Sun::Solaris::Kstat->new();

my $schema = $HMS::Schema::schema;
my $rrd_step = $HMS::Schema::rrd_step;
my $rrd_heartbeat = $HMS::Schema::rrd_heartbeat;
my $rrd_min = $HMS::Schema::rrd_min;
my $rrd_max = $HMS::Schema::rrd_max;
my $rrd_rra = $HMS::Schema::rrd_rra;

RRDp::start("/opt/csw/bin/rrdtool");

my @cpu_names = HMS::Utils::get_cpu_name($kstat);
my @network_interface_names = HMS::Utils::get_network_interface_name($kstat);
my @disk_names = HMS::Utils::get_disk_name($kstat);

my $item_names = {
    cpu => \@cpu_names,
    network => \@network_interface_names,
    disk => \@disk_names,
};

foreach my $class (keys %{$schema}) {
    if ($class eq "os" or $class eq "memory") {
        my $rrd_filename = $rrd_dir . "/$class.rrd";

        my @ds;
        foreach my $metric (keys %{$schema->{$class}}) {
            my $rrd_ds_type = $schema->{$class}->{$metric}->{rrd_ds_type};
            push @ds, "DS:$metric:$rrd_ds_type:$rrd_heartbeat:$rrd_min:$rrd_max";
        }

        RRDp::cmd (
            "create", $rrd_filename,
            "--step", $rrd_step,
            @ds,
            $rrd_rra,
        );

        RRDp::read();
        print "RRD $rrd_filename created\n";
    }

    if ($class eq "cpu" or $class eq "network" or $class eq "disk") {
        foreach my $metric (keys %{$schema->{$class}}) {
            my $rrd_filename = $rrd_dir . "/$class-$metric.rrd";

            my @ds;
            my $rrd_ds_type = $schema->{$class}->{$metric}->{rrd_ds_type};

            foreach my $item (@{$item_names->{$class}}) {
                push @ds, "DS:$item:$rrd_ds_type:$rrd_heartbeat:$rrd_min:$rrd_max";
            }

            RRDp::cmd (
                "create", $rrd_filename,
                "--step", $rrd_step,
                @ds,
                $rrd_rra,
            );

            RRDp::read();
            print "RRD $rrd_filename created\n";
        }
    }
}

RRDp::end();
