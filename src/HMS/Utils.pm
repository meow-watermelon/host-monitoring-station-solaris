package HMS::Utils;

use warnings;
use strict;

use HMS::Disk;
use HMS::Network;
use Sys::Hostname;

sub get_hostname_fqdn {
    my $hostname = hostname;

    return $hostname;
}

sub get_cpu_name {
    my $kstat = $_[0];
    my @cpus;

    foreach my $instance (keys %{$kstat->{cpu_info}}) {
        push @cpus, "cpu$instance";
    }

    return @cpus;
}

sub get_network_interface_name {
    my $kstat = $_[0];
    my @network_interfaces;

    my @skip_devices = @HMS::Network::skip_devices;

    foreach my $module (keys %{$kstat}) {
        if (grep {$_ eq $module} @skip_devices) {
            next;
        }

        foreach my $instance (keys %{$kstat->{$module}}) {
            foreach my $name (keys %{$kstat->{$module}->{$instance}}) {
                if ($kstat->{$module}->{$instance}->{$name}->{class} eq "net") {
                    push @network_interfaces, $name;
                }
            }
        }
    }

    return @network_interfaces;
}

sub get_disk_name {
    my $kstat = $_[0];
    my @disk_names;

    my @device_class = @HMS::Disk::device_class;

    foreach my $module (keys %{$kstat}) {
        foreach my $instance (keys %{$kstat->{$module}}) {
            foreach my $name (keys %{$kstat->{$module}->{$instance}}) {
                if (grep {$_ eq $kstat->{$module}->{$instance}->{$name}->{class}} @device_class) {
                    (my $disk_name = $name) =~ tr/,/_/;
                    push @disk_names, $disk_name;
                }
            }
        }
    }

    return @disk_names;
}

1;
