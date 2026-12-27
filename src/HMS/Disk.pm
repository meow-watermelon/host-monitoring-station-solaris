package HMS::Disk;

use warnings;
use strict;

use HMS::Schema;

our @device_class = qw(disk partition);
my @disk_metrics = keys %{$HMS::Schema::schema->{disk}};

sub get_disk {
    my $ref = $_[0];
    my $kstat = $_[1];

    foreach my $module (keys %{$kstat}) {
        foreach my $instance (keys %{$kstat->{$module}}) {
            foreach my $name (keys %{$kstat->{$module}->{$instance}}) {
                if (grep {$_ eq $kstat->{$module}->{$instance}->{$name}->{class}} @device_class) {
                    # RRD database does not support comma(,) in data source name
                    (my $disk_name = $name) =~ tr/,/_/;

                    for my $metric (@disk_metrics) {
                        $ref->{$disk_name}->{$metric} = $kstat->{$module}->{$instance}->{$name}->{$metric};
                    }
                }
            }
        }
    }

    return;
}

1;
