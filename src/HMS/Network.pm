package HMS::Network;

use warnings;
use strict;

use HMS::Schema;

our @skip_devices = qw(lo streams);
my @network_metrics = keys %{$HMS::Schema::schema->{network}};

sub get_network {
    my $ref = $_[0];
    my $kstat = $_[1];

    foreach my $module (keys %{$kstat}) {
        if (grep {$_ eq $module} @skip_devices) {
            next;
        }

        foreach my $instance (keys %{$kstat->{$module}}) {
            foreach my $name (keys %{$kstat->{$module}->{$instance}}) {
                if ($kstat->{$module}->{$instance}->{$name}->{class} eq "net") {
                    for my $metric (@network_metrics) {
                        $ref->{$name}->{$metric} = $kstat->{$module}->{$instance}->{$name}->{$metric};
                    }
                }
            }
        }
    }

    return;
}

1;
