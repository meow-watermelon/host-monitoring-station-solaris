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
use HMS::CPU;
use HMS::Disk;
use HMS::Memory;
use HMS::Network;
use HMS::OS;
use HMS::Schema;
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

# construct metrics hash reference
my $kstat = Sun::Solaris::Kstat->new();
my $metrics;

foreach my $class (keys %{$HMS::Schema::schema}) {
    $metrics->{$class} = {};
}

HMS::CPU::get_cpu($metrics->{cpu}, $kstat);
HMS::Disk::get_disk($metrics->{disk}, $kstat);
HMS::Memory::get_memory($metrics->{memory}, $kstat);
HMS::Network::get_network($metrics->{network}, $kstat);
HMS::OS::get_loadavg($metrics->{os}, $kstat);
HMS::OS::get_file_cache($metrics->{os}, $kstat);
HMS::OS::get_procs($metrics->{os}, $kstat);
HMS::OS::get_context_switch($metrics->{os}, $kstat);

my $schema = $HMS::Schema::schema;

RRDp::start("/opt/csw/bin/rrdtool");

foreach my $class (keys %{$schema}) {
    if ($class eq "os" or $class eq "memory") {
        my $rrd_filename = $rrd_dir . "/$class.rrd";

        my @sorted_metric_keys = sort keys %{$metrics->{$class}};
        my @sorted_metric_values = map {$metrics->{$class}->{$_}} @sorted_metric_keys;
        my $template = join(":", @sorted_metric_keys);
        my $data = join(":", "N", @sorted_metric_values);

        RRDp::cmd (
            "update", $rrd_filename,
            "--template",
            $template,
            $data,
        );
        
        RRDp::read();
    }

    if ($class eq "cpu" or $class eq "network" or $class eq "disk") {
        foreach my $metric (keys %{$schema->{$class}}) {
            my $rrd_filename = $rrd_dir . "/$class-$metric.rrd";

            my @sorted_metric_keys = sort keys %{$metrics->{$class}};
            my @sorted_metric_values = map {$metrics->{$class}->{$_}->{$metric}} @sorted_metric_keys;
            my $template = join(":", @sorted_metric_keys);
            my $data = join(":", "N", @sorted_metric_values);

            RRDp::cmd (
                "update", $rrd_filename,
                "--template",
                $template,
                $data,
            );
            
            RRDp::read();
        }
    }
}

RRDp::end();
