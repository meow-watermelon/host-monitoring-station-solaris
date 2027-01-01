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

use CGI qw(:standard);
use HMS::Graph;
use HMS::Utils;

# permit HTTP GET method only
if (request_method() ne "GET") {
    print header(
        -status => "405 Method Not Allowed",
        -type => "text/plain",
        -Allow => "GET"
    );

    print "Method Not Allowed\n";
    exit 0;
}

# set up RRD database + graph directories
my $rrd_dir = $ENV{HMS_RRD_DIR};
my $rrd_graph_dir = $ENV{HMS_RRD_GRAPH_DIR};

# get URL params
my $size = param("size");
my $start = param("start");
my $end = param("end");

if (defined($size) and exists $HMS::Graph::size->{$size}) {
    $size = $HMS::Graph::size->{$size};
} else {
    $size = $HMS::Graph::default_size;
}

# populate graphs
RRDp::start("/opt/csw/bin/rrdtool");

# validate RRD graph time range parameters
if (!$start) {
    $start = "end-8h";
}

if (!$end) {
    $end = "now";
}

if (HMS::Graph::check_rrd_graph_time_range($start, $end)) {
    $start = "end-8h";
    $end = "now";
}

HMS::Graph::plot_os_graph($rrd_dir, $rrd_graph_dir, $size->[0], $size->[1], $start, $end);
HMS::Graph::plot_memory_graph($rrd_dir, $rrd_graph_dir, $size->[0], $size->[1], $start, $end);
HMS::Graph::plot_cpu_graph($rrd_dir, $rrd_graph_dir, $size->[0], $size->[1], $start, $end);
HMS::Graph::plot_disk_graph($rrd_dir, $rrd_graph_dir, $size->[0], $size->[1], $start, $end);
HMS::Graph::plot_network_graph($rrd_dir, $rrd_graph_dir, $size->[0], $size->[1], $start, $end);

RRDp::end();

# get fully qualified hostname
my $hostname = escapeHTML(HMS::Utils::get_hostname_fqdn());

# render HTML
print header(-type => "text/html");

print <<EOF;
<!DOCTYPE html>
<html>
<head>
    <title>Host Monitoring Station for Solaris</title>
    <style>
        img {
            display: block;
            margin-left: auto;
            margin-right: auto;
            padding: 10px;
        }
        div {
            display: flex;
            justify-content: space-between;
        }
    </style>
</head>

<body>
    <h1 style="text-align:center">Host Monitoring Station for Solaris</h1>
    <h2 style="text-align:center">$hostname</h2>
    <hr>
    <h2 style="text-align:center">OS Running Metrics</h2>
    <div>
        <img src="/graph/os-loadavg.png" alt="loadavg">
        <img src="/graph/os-file-cache.png" alt="file_cache">
    </div>
    <div>
        <img src="/graph/os-procs.png" alt="procs">
        <img src="/graph/os-context-switch.png" alt="context_switch">
    </div>
    <hr>
    <h2 style="text-align:center">CPU Metrics</h2>
    <div>
        <img src="/graph/cpu-clock-speed.png" alt="cpu_freq">
    </div>
    <hr>
    <h2 style="text-align:center">Memory Metrics</h2>
    <div>
        <img src="/graph/memory-memory-usage.png" alt="memory">
        <img src="/graph/memory-swap-usage.png" alt="swap">
    </div>
    <div>
        <img src="/graph/memory-page-faults.png" alt="page_faults">
    </div>
    <hr>
    <h2 style="text-align:center">Disk Metrics</h2>
    <div>
        <img src="/graph/disk-reads.png" alt="read_io">
        <img src="/graph/disk-writes.png" alt="write_io">
    </div>
    <div>
        <img src="/graph/disk-nread.png" alt="read_bytes">
        <img src="/graph/disk-nwritten.png" alt="write_bytes">
    </div>
    <hr>
    <h2 style="text-align:center">Network Metrics</h2>
    <div>
        <img src="/graph/network-rbytes64.png" alt="rbytes64">
        <img src="/graph/network-obytes64.png" alt="obytes64">
    </div>
    <div>
        <img src="/graph/network-ierrors.png" alt="ierrors">
        <img src="/graph/network-oerrors.png" alt="oerrors">
    </div>
    <div>
        <img src="/graph/network-collisions.png" alt="collisions">
    </div>
    <hr>
</body>
</html>
EOF
