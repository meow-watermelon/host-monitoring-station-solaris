package HMS::Graph;

use warnings;
use strict;

use lib '/opt/csw/share/perl/csw';

eval {
    require RRDp;
};

if ($@) {
    die "ERROR: failed to load RRD library: $@\n";
}

use HMS::Schema;
use HMS::Utils;
use Sun::Solaris::Kstat;

my $schema = $HMS::Schema::schema;

our $size = {
    small => [600, 200],
    medium => [900, 300],
    large => [1200, 400],
};

our $default_size = $size->{medium};

our @color_plate = (
    "#191970",
    "#FF0000",
    "#00FF00",
    "#0000FF",
    "#FF8C00",
    "#00FFFF",
    "#FF00FF",
    "#800000",
    "#808000",
    "#008000",
    "#800080",
    "#008080",
    "#000080",
);

my $kstat = Sun::Solaris::Kstat->new();

my @cpu_names = HMS::Utils::get_cpu_name($kstat);
my @network_interface_names = HMS::Utils::get_network_interface_name($kstat);
my @disk_names = HMS::Utils::get_disk_name($kstat);

our $graph_config = {
    os => {
        loadavg => {
            title => "Load Average 1min / 5min / 15min",
            vertical_label => "load",
            graph_filename => "os-loadavg.png",
        },
        num_total_procs => {
            title => "Processes States",
            vertical_label => "count",
            graph_filename => "os-procs.png",
        },
        num_used_file_cache => {
            title => "File Cache Objects Usage",
            vertical_label => "count",
            graph_filename => "os-file-cache.png",
        },
        num_context_switch => {
            title => "Context Switches States (per second)",
            vertical_label => "count/second",
            graph_filename => "os-context-switch.png",
        },
    },
    memory => {
        memory_usage => {
            title => "Memory Usage (kB)",
            vertical_label => "kB",
            graph_filename => "memory-memory-usage.png",
        },
        swap_usage => {
            title => "Swap Usage (kB)",
            vertical_label => "kB",
            graph_filename => "memory-swap-usage.png",
        },
        page_faults => {
            title => "Page Faults (per second)",
            vertical_label => "count/second",
            graph_filename => "memory-page-faults.png",
        },
    },
    cpu => {
        clock_speed => {
            title => "CPU Running Frequency",
            vertical_label => "MHz",
            graph_filename => "cpu-clock-speed.png",
        },
    },
    disk => {
        reads => {
            title => "Number of Read I/O (per second)",
            vertical_label => "count/second",
            graph_filename => "disk-reads.png",
        },
        writes => {
            title => "Number of Write I/O (per second)",
            vertical_label => "count/second",
            graph_filename => "disk-writes.png",
        },
        nread => {
            title => "Number of Read Bytes (per second)",
            vertical_label => "bytes/second",
            graph_filename => "disk-nread.png",
        },
        nwritten => {
            title => "Number of Write Bytes (per second)",
            vertical_label => "bytes/second",
            graph_filename => "disk-nwritten.png",
        },
    },
    network => {
        obytes64 => {
            title => "Number of Transmitted Bytes (per second)",
            vertical_label => "bytes/second",
            graph_filename => "network-obytes64.png",
        },
        rbytes64 => {
            title => "Number of Received Bytes (per second)",
            vertical_label => "bytes/second",
            graph_filename => "network-rbytes64.png",
        },
        oerrors => {
            title => "Number of Output Errors (per second)",
            vertical_label => "count/second",
            graph_filename => "network-oerrors.png",
        },
        ierrors => {
            title => "Number of Input Errors (per second)",
            vertical_label => "count/second",
            graph_filename => "network-ierrors.png",
        },
        collisions => {
            title => "Number of Collisions (per second)",
            vertical_label => "count/second",
            graph_filename => "network-collisions.png",
        },
    },
};

sub rotate_color_plate {
    my $item_number = $_[0];
    my @final_color_plate;

    my ($rotate_count, $extra_color_count) = (int($item_number / scalar(@color_plate)), $item_number % scalar(@color_plate));

    foreach my $count (1 .. $rotate_count) {
        push @final_color_plate, @color_plate;
    }

    push @final_color_plate, @color_plate[0 .. ($extra_color_count - 1)];

    return @final_color_plate;
}

sub check_rrd_graph_time_range {
    my $start = $_[0];
    my $end = $_[1];

    eval {
        RRDp::cmd(
            "graph", "/dev/null",
            "--start", $start,
            "--end", $end,
            "--only-graph"
        );

        RRDp::read();
    };

    # return 1 if error is detected on $start / $end
    if ($@) {
        warn "wrong RRD graph time range: start: [$start] end: [$end]\n";
        return 1;
    } else {
        return 0;
    }
}

sub plot_os_graph {
    my $rrd_dir = $_[0];
    my $rrd_graph_dir = $_[1];
    my $width = $_[2];
    my $height = $_[3];
    my $start = $_[4];
    my $end = $_[5];
    my $rrd_commands = {
        map {$_ => []} keys %{$graph_config->{os}},
    };

    my $rrd_filename = $rrd_dir . "/os.rrd";

    # construct loadavg RRD commands
    foreach my $metric_name (qw(loadavg_1min loadavg_5min loadavg_15min)) {
        my $graph_tag = $schema->{os}->{$metric_name}->{graph_tag};
        if ($graph_tag eq "loadavg") {
            my $style = $schema->{os}->{$metric_name}->{style};
            my $color = $schema->{os}->{$metric_name}->{color};
            my $label = $schema->{os}->{$metric_name}->{label};

            push @{$rrd_commands->{loadavg}}, "DEF:$metric_name=$rrd_filename:$metric_name:AVERAGE";
            push @{$rrd_commands->{loadavg}}, "$style:$metric_name$color:\"$label\"";
            push @{$rrd_commands->{loadavg}}, "GPRINT:$metric_name:MAX:\"max\\: %6.2lf\"";
            push @{$rrd_commands->{loadavg}}, "GPRINT:$metric_name:MIN:\"min\\: %6.2lf\"";
            push @{$rrd_commands->{loadavg}}, "GPRINT:$metric_name:LAST:\"last\\: %6.2lf \\j\"";
        }
    }

    # construct procs / file cache / context switch RRD commands
    foreach my $metric_name (qw(num_total_procs num_used_file_cache num_context_switch)) {
        my $graph_tag = $schema->{os}->{$metric_name}->{graph_tag};

        if ($graph_tag eq $metric_name) {
            my $style = $schema->{os}->{$metric_name}->{style};
            my $color = $schema->{os}->{$metric_name}->{color};
            my $label = $schema->{os}->{$metric_name}->{label};

            push @{$rrd_commands->{$graph_tag}}, "DEF:$metric_name=$rrd_filename:$metric_name:AVERAGE";
            push @{$rrd_commands->{$graph_tag}}, "$style:$metric_name$color:\"$label\"";
            push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:MAX:\"max\\: %8.0lf\"";
            push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:MIN:\"min\\: %8.0lf\"";
            push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:LAST:\"last\\: %8.0lf \\j\"";
        }
    }

    # plot graphs
    foreach my $graph_config_tag (keys %{$graph_config->{os}}) {
        RRDp::cmd(
            "graph", $rrd_graph_dir . "/" . $graph_config->{os}->{$graph_config_tag}->{graph_filename},
            "--start", $start,
            "--end", $end,
            "--width", $width,
            "--height", $height,
            "--imgformat", "PNG",
            "--units-exponent", 0,
            "--lower-limit", 0,
            "--vertical-label", "\"$graph_config->{os}->{$graph_config_tag}->{vertical_label}\"",
            "--title", "\"$graph_config->{os}->{$graph_config_tag}->{title}\"",
            @{$rrd_commands->{$graph_config_tag}},
        );

        RRDp::read();
    }

    return;
}

sub plot_memory_graph {
    my $rrd_dir = $_[0];
    my $rrd_graph_dir = $_[1];
    my $width = $_[2];
    my $height = $_[3];
    my $start = $_[4];
    my $end = $_[5];
    my $rrd_commands = {
        map {$_ => []} keys %{$graph_config->{memory}},
    };

    my $rrd_filename = $rrd_dir . "/memory.rrd";

    # construct memory RRD commands
    # not using keys %hash directly to avoid lines overriding
    foreach my $metric_name (qw(memory_total memory_free swap_total swap_free major_page_faults)) {
        my $graph_tag = $schema->{memory}->{$metric_name}->{graph_tag};

        foreach my $graph_config_tag (keys %{$graph_config->{memory}}) {
            if ($graph_config_tag eq $graph_tag) {
                my $style = $schema->{memory}->{$metric_name}->{style};
                my $color = $schema->{memory}->{$metric_name}->{color};
                my $label = $schema->{memory}->{$metric_name}->{label};

                push @{$rrd_commands->{$graph_tag}}, "DEF:$metric_name=$rrd_filename:$metric_name:AVERAGE";
                push @{$rrd_commands->{$graph_tag}}, "$style:$metric_name$color:\"$label\"";
                push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:MAX:\"max\\: %10.0lf\"";
                push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:MIN:\"min\\: %10.0lf\"";
                push @{$rrd_commands->{$graph_tag}}, "GPRINT:$metric_name:LAST:\"last\\: %10.0lf \\j\"";

                last;
            }
        }
    }

    # plot graphs
    foreach my $graph_config_tag (keys %{$graph_config->{memory}}) {
        RRDp::cmd(
            "graph", $rrd_graph_dir . "/" . $graph_config->{memory}->{$graph_config_tag}->{graph_filename},
            "--start", $start,
            "--end", $end,
            "--width", $width,
            "--height", $height,
            "--imgformat", "PNG",
            "--units-exponent", 0,
            "--lower-limit", 0,
            "--vertical-label", "\"$graph_config->{memory}->{$graph_config_tag}->{vertical_label}\"",
            "--title", "\"$graph_config->{memory}->{$graph_config_tag}->{title}\"",
            @{$rrd_commands->{$graph_config_tag}},
        );

        RRDp::read();
    }

    return;
}

sub plot_cpu_graph {
    my $rrd_dir = $_[0];
    my $rrd_graph_dir = $_[1];
    my $width = $_[2];
    my $height = $_[3];
    my $start = $_[4];
    my $end = $_[5];
    my $rrd_commands = {
        map {$_ => []} keys %{$graph_config->{cpu}},
    };

    # construct color plate
    my @final_color_plate = rotate_color_plate(scalar(@cpu_names));

    # construct cpu RRD commands
    foreach my $metric_name (qw(clock_speed)) {
        my $rrd_filename = $rrd_dir . "/cpu-${metric_name}.rrd";

        my $cpu_index = 0;

        foreach my $cpu (sort @cpu_names) {
            my $graph_tag = $schema->{cpu}->{$metric_name}->{graph_tag};

            foreach my $graph_config_tag (keys %{$graph_config->{cpu}}) {
                    if ($graph_config_tag eq $graph_tag) {
                    my $style = $schema->{cpu}->{$metric_name}->{style};
                    my $color = $final_color_plate[$cpu_index];
                    my $label = $cpu;

                    push @{$rrd_commands->{$graph_tag}}, "DEF:$cpu=$rrd_filename:$cpu:AVERAGE";
                    push @{$rrd_commands->{$graph_tag}}, "$style:$cpu$color:\"$label\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$cpu:MAX:\"max\\: %5.0lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$cpu:MIN:\"min\\: %5.0lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$cpu:LAST:\"last\\: %5.0lf \\j\"";

                    last;
                }
            }

            ++$cpu_index;
        }
    }

    # plot graphs
    foreach my $graph_config_tag (keys %{$graph_config->{cpu}}) {
        RRDp::cmd(
            "graph", $rrd_graph_dir . "/" . $graph_config->{cpu}->{$graph_config_tag}->{graph_filename},
            "--start", $start,
            "--end", $end,
            "--width", $width,
            "--height", $height,
            "--imgformat", "PNG",
            "--units-exponent", 0,
            "--lower-limit", 0,
            "--vertical-label", "\"$graph_config->{cpu}->{$graph_config_tag}->{vertical_label}\"",
            "--title", "\"$graph_config->{cpu}->{$graph_config_tag}->{title}\"",
            @{$rrd_commands->{$graph_config_tag}},
        );

        RRDp::read();
    }

    return;
}

sub plot_disk_graph {
    my $rrd_dir = $_[0];
    my $rrd_graph_dir = $_[1];
    my $width = $_[2];
    my $height = $_[3];
    my $start = $_[4];
    my $end = $_[5];
    my $rrd_commands = {
        map {$_ => []} keys %{$graph_config->{disk}},
    };

    # construct color plate
    my @final_color_plate = rotate_color_plate(scalar(@disk_names));

    # construct disk RRD commands
    foreach my $metric_name (qw(reads writes nread nwritten)) {
        my $rrd_filename = $rrd_dir . "/disk-${metric_name}.rrd";

        my $disk_index = 0;

        foreach my $disk (sort @disk_names) {
            my $graph_tag = $schema->{disk}->{$metric_name}->{graph_tag};

            foreach my $graph_config_tag (keys %{$graph_config->{disk}}) {
                    if ($graph_config_tag eq $graph_tag) {
                    my $style = $schema->{disk}->{$metric_name}->{style};
                    my $color = $final_color_plate[$disk_index];
                    my $label = $disk;

                    push @{$rrd_commands->{$graph_tag}}, "DEF:$disk=$rrd_filename:$disk:AVERAGE";
                    push @{$rrd_commands->{$graph_tag}}, "$style:$disk$color:\"$label\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$disk:MAX:\"max\\: %12.2lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$disk:MIN:\"min\\: %12.2lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$disk:LAST:\"last\\: %12.2lf \\j\"";

                    last;
                }
            }

            ++$disk_index;
        }

    }

    # plot graphs
    foreach my $graph_config_tag (keys %{$graph_config->{disk}}) {
        RRDp::cmd(
            "graph", $rrd_graph_dir . "/" . $graph_config->{disk}->{$graph_config_tag}->{graph_filename},
            "--start", $start,
            "--end", $end,
            "--width", $width,
            "--height", $height,
            "--imgformat", "PNG",
            "--units-exponent", 0,
            "--lower-limit", 0,
            "--vertical-label", "\"$graph_config->{disk}->{$graph_config_tag}->{vertical_label}\"",
            "--title", "\"$graph_config->{disk}->{$graph_config_tag}->{title}\"",
            @{$rrd_commands->{$graph_config_tag}},
        );

        RRDp::read();
    }

    return;
}

sub plot_network_graph {
    my $rrd_dir = $_[0];
    my $rrd_graph_dir = $_[1];
    my $width = $_[2];
    my $height = $_[3];
    my $start = $_[4];
    my $end = $_[5];
    my $rrd_commands = {
        map {$_ => []} keys %{$graph_config->{network}},
    };

    # construct color plate
    my @final_color_plate = rotate_color_plate(scalar(@network_interface_names));

    # construct network RRD commands
    foreach my $metric_name (qw(obytes64 rbytes64 oerrors ierrors collisions)) {
        my $rrd_filename = $rrd_dir . "/network-${metric_name}.rrd";

        my $network_interface_index = 0;

        foreach my $network_interface (sort @network_interface_names) {
            my $graph_tag = $schema->{network}->{$metric_name}->{graph_tag};

            foreach my $graph_config_tag (keys %{$graph_config->{network}}) {
                    if ($graph_config_tag eq $graph_tag) {
                    my $style = $schema->{network}->{$metric_name}->{style};
                    my $color = $final_color_plate[$network_interface_index];
                    my $label = $network_interface;

                    push @{$rrd_commands->{$graph_tag}}, "DEF:$network_interface=$rrd_filename:$network_interface:AVERAGE";
                    push @{$rrd_commands->{$graph_tag}}, "$style:$network_interface$color:\"$label\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$network_interface:MAX:\"max\\: %12.2lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$network_interface:MIN:\"min\\: %12.2lf\"";
                    push @{$rrd_commands->{$graph_tag}}, "GPRINT:$network_interface:LAST:\"last\\: %12.2lf \\j\"";

                    last;
                }
            }

            ++$network_interface_index;
        }

    }

    # plot graphs
    foreach my $graph_config_tag (keys %{$graph_config->{network}}) {
        RRDp::cmd(
            "graph", $rrd_graph_dir . "/" . $graph_config->{network}->{$graph_config_tag}->{graph_filename},
            "--start", $start,
            "--end", $end,
            "--width", $width,
            "--height", $height,
            "--imgformat", "PNG",
            "--units-exponent", 0,
            "--lower-limit", 0,
            "--vertical-label", "\"$graph_config->{network}->{$graph_config_tag}->{vertical_label}\"",
            "--title", "\"$graph_config->{network}->{$graph_config_tag}->{title}\"",
            @{$rrd_commands->{$graph_config_tag}},
        );

        RRDp::read();
    }

    return;
}

1;
