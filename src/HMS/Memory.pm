package HMS::Memory;

use warnings;
use strict;

# get page size
# Perl 5.6.1 in Solaris 9 does not export proper page size
my $page_size;

eval {
    require POSIX;
    $page_size = POSIX::sysconf(POSIX::_SC_PAGESIZE());
};

# fallback for POSIX module
if ($@) {
    chomp($page_size = `/usr/bin/pagesize`);
}

my $swap_block_size = 512;

sub get_memory {
    my $ref = $_[0];
    my $kstat = $_[1];

    # number of major page faults
    my $major_page_faults = 0;

    foreach my $cpu (keys %{$kstat->{cpu_stat}}) {
        $major_page_faults += $kstat->{cpu_stat}->{$cpu}->{"cpu_stat$cpu"}->{maj_fault};
    }

    $ref->{major_page_faults} = $major_page_faults;

    # total and free memory - unit: kB
    $ref->{memory_total} = $kstat->{unix}->{0}->{system_pages}->{physmem} * $page_size / 1024;
    $ref->{memory_free} = $kstat->{unix}->{0}->{system_pages}->{freemem} * $page_size / 1024;

    # swap usage - unit: kB

    $ref->{swap_total} = 0;
    $ref->{swap_free} = 0;

    open my $swap, "-|", "/usr/sbin/swap -l" or do {
        warn "WARNING: failed to run swap: $!\n";

        return;
    };

    while (defined(my $line = <$swap>)) {
        chomp $line;
        if ($line =~ /^swapfile/) {
            next;
        }

        my ($swap_total_blocks, $swap_free_blocks) = (split /\s+/, $line)[-2, -1];

        $ref->{swap_total} += $swap_total_blocks * $swap_block_size / 1024;
        $ref->{swap_free} += $swap_free_blocks * $swap_block_size / 1024;
    }

    close $swap or do {
        warn "WARNING: failed to close filehandle: $!\n";

        return;
    };

    return;
}

1;
