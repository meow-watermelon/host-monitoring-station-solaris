package HMS::Schema;

use warnings;
use strict;

our $rrd_step = 60;
our $rrd_heartbeat = 300;
our $rrd_min = 0;
our $rrd_max = "U";

# row 525600 = (365 * 24 * 60 * 60) / rrd_step
our $rrd_rra = "RRA:AVERAGE:0.5:1:525600";

our $schema = {
    os => {
        loadavg_1min => {
            graph_tag => "loadavg",
            color => "#FF0000",
            style => "LINE1",
            label => "LoadAvg 1min",
            rrd_ds_type => "GAUGE",
        },
        loadavg_5min => {
            graph_tag => "loadavg",
            color => "#00FF00",
            style => "LINE1",
            label => "LoadAvg 5min",
            rrd_ds_type => "GAUGE",
        },
        loadavg_15min => {
            graph_tag => "loadavg",
            color => "#0000FF",
            style => "LINE1",
            label => "LoadAvg 15min",
            rrd_ds_type => "GAUGE",
        },
        num_total_procs => {
            graph_tag => "num_total_procs",
            color => "#FF0000",
            style => "LINE1",
            label => "Number of Total Processes",
            rrd_ds_type => "GAUGE",
        },
        num_used_file_cache => {
            graph_tag => "num_used_file_cache",
            color => "#FF0000",
            style => "LINE1",
            label => "Number of Used File Cache Objects",
            rrd_ds_type => "GAUGE",
        },
        num_context_switch => {
            graph_tag => "num_context_switch",
            color => "#FF0000",
            style => "LINE1",
            label => "Number of Context Switches",
            rrd_ds_type => "DERIVE",
        },
    },
    memory => {
        memory_total => {
            graph_tag => "memory_usage",
            color => "#00FF7F",
            style => "LINE3",
            label => "Total Memory",
            rrd_ds_type => "GAUGE",
        },
        memory_free => {
            graph_tag => "memory_usage",
            color => "#800080",
            style => "LINE1",
            label => "Free Memory",
            rrd_ds_type => "GAUGE",
        },
        swap_total => {
            graph_tag => "swap_usage",
            color => "#00FF7F",
            style => "LINE3",
            label => "Total Swap",
            rrd_ds_type => "GAUGE",
        },
        swap_free => {
            graph_tag => "swap_usage",
            color => "#800080",
            style => "LINE1",
            label => "Free Swap",
            rrd_ds_type => "GAUGE",
        },
        major_page_faults => {
            graph_tag => "page_faults",
            color => "#00FF00",
            style => "LINE1",
            label => "Major Page Faults",
            rrd_ds_type => "DERIVE",
        },
    },
    cpu => {
        clock_speed => {
            graph_tag => "clock_speed",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "GAUGE",
        }
    },
    disk => {
        reads => {
            graph_tag => "reads",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        writes => {
            graph_tag => "writes",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        nread => {
            graph_tag => "nread",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        nwritten => {
            graph_tag => "nwritten",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
    },
    network => {
        obytes64 => {
            graph_tag => "obytes64",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        rbytes64 => {
            graph_tag => "rbytes64",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        oerrors => {
            graph_tag => "oerrors",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        ierrors => {
            graph_tag => "ierrors",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
        collisions => {
            graph_tag => "collisions",
            color => undef,
            style => "LINE1",
            label => undef,
            rrd_ds_type => "DERIVE",
        },
    },
};

1
