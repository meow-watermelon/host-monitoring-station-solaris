package HMS::OS;

use warnings;
use strict;

sub get_loadavg {
    my $ref = $_[0];
    my $kstat = $_[1];

    # ref.:
    # $ egrep 'FSCALE|FSHIFT' /usr/include/sys/param.h
    # #define FSHIFT  8               /* bits to right of fixed binary point */
    # #define FSCALE  (1<<FSHIFT)

    my $FSCALE = 256;

    $ref->{loadavg_1min} = $kstat->{unix}->{0}->{system_misc}->{avenrun_1min} / $FSCALE;
    $ref->{loadavg_5min} = $kstat->{unix}->{0}->{system_misc}->{avenrun_5min} / $FSCALE;
    $ref->{loadavg_15min} = $kstat->{unix}->{0}->{system_misc}->{avenrun_15min} / $FSCALE;

    return;
}

sub get_file_cache {
    my $ref = $_[0];
    my $kstat = $_[1];

    $ref->{num_used_file_cache} = $kstat->{unix}->{0}->{file_cache}->{buf_inuse};

    return;
}

sub get_procs {
    my $ref = $_[0];
    my $kstat = $_[1];

    $ref->{num_total_procs} = $kstat->{unix}->{0}->{system_misc}->{nproc};

    return;
}

sub get_context_switch {
    my $ref = $_[0];
    my $kstat = $_[1];

    my $total_context_switch = 0;
    foreach my $cpu (keys %{$kstat->{cpu_stat}}) {
        $total_context_switch += $kstat->{cpu_stat}->{$cpu}->{"cpu_stat$cpu"}->{pswitch};
    }

    $ref->{num_context_switch} = $total_context_switch;

    return;
}

1;
