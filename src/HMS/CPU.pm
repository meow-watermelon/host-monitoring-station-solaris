package HMS::CPU;

use warnings;
use strict;

sub get_cpu {
    my $ref = $_[0];
    my $kstat = $_[1];

    foreach my $cpu (keys %{$kstat->{cpu_info}}) {
        $ref->{"cpu$cpu"}->{clock_speed} = $kstat->{cpu_info}->{$cpu}->{"cpu_info$cpu"}->{clock_MHz};
    }

    return;
}

1;
