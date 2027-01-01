# Host Monitoring Station for Solaris

## Intro

Host Monitoring Station(HMS) for Solaris is a complete re-write of my original home-brew standalone monitoring system. The [original HMS](https://github.com/meow-watermelon/host-monitoring-station) is running on Linux operating system and written in Python. HMS for Solaris is written in Perl but providing similar metrics collection and web UI.

HMS for Solaris is developed under my Sun Blade 100 workstation with Perl 5.6.1 + Apache 1.3.34 from Solaris 9. In order to keep external dependencies to a minimum, I installed only the `CSWpm-rrdtool` package from OpenCSW. Please be aware, the XS-based RRD Perl module is not usable due to the original Perl version on Solaris 9 is too old, which is not compatible with the XS-based RRD Perl module. The stack uses `RRDp` module instead which utilizing command line pipes to achieve the compatibility.

I would like to make it clear that this stack has been ONLY tested on Solaris 9. If any user tries HMS for Solaris on other Solaris versions and it works, please let me know. I would like to update the information in this document. Thanks in advance!

## Components

HMS for Solaris is constructed by the following components:

* RRD Databases Bootstrap Utility
* System Metrics Poller
* Apache CGI Program

**RRD Databases Bootstrap Utility** is a utility to help users bootstrap RRD databases schema.

**System Metrics Poller** is an application to collect system metrics and write the values to local RRDtool TSDB.

**Apache CGI Program** is an Apache CGI program that to render HTML and display RRD graphs. I shipped a `httpd.conf` configuration file as reference.

## Package Structure

All source codes are located under the `src` directory. Please **DO NOT** change any filename or subdirectory name.

```
├── config
│   └── etc
│       └── apache
│           └── httpd.conf
├── LICENSE
├── README.md
├── screenshots
│   └── hms-solaris-full-page.png
└── src
    ├── HMS
    │   ├── CPU.pm
    │   ├── Disk.pm
    │   ├── Graph.pm
    │   ├── Memory.pm
    │   ├── Network.pm
    │   ├── OS.pm
    │   ├── Schema.pm
    │   └── Utils.pm
    ├── hms_bootstrap_rrd.pl
    ├── hms_metrics_poller.pl
    └── hms.pl
```

`HMS` directory is the core module package of HMS for Solaris. This module includes all necessary functions and variables to collect metrics and generate RRD graphs.

`hms_bootstrap_rrd.pl` is the **RRD Databases Bootstrap Utility**.

`hms_metrics_poller.pl` is the **System Metrics Poller**.

`hms.pl` is the **Apache CGI Program**.

## Dependencies

HMS for Solaris is written in Perl 5.6.1.

Following Perl modules are needed:

```
Getopt::Long (shipped with Solaris 9)
RRDp
CGI.pm (shipped with Solaris 9)
Sun::Solaris::Kstat (shipped with Solaris 9)
Sys::Hostname (shipped with Solaris 9)
```

## RRD Database Attributes

| Feature                | Default Value |
| ---------------------- | ------------- |
| Sampling Interval      | 60 seconds    |
| Data Resolution        | 1 minute      |
| Data Retention         | 365 days      |
| Consolidation Function | AVERAGE       |

## Installation and Configuration

In order to make the installation and configuration easier, I did not create any 3rd-party package. Users can clone the whole repository and configure some parameters to start running HMS for Solaris.

Please follow the instructions below to set up and run HMS for Solaris:

1. Clone the whole repository in a directory.
```
$ git clone https://github.com/meow-watermelon/host-monitoring-station-solaris.git
```

2. Configure the HMS for Solaris configuration file `config/etc/apache/httpd.conf`. In this file, please define **HMS_RRD_DIR** variable to a proper directory to save RRD databases and **HMS_RRD_GRAPH_DIR** variable to a proper directory to save RRD graphs. In my case, both RRD databases and RRD graphs are stored in a NFS share mount from my Dell T40 server.

3. Bootstrap RRD databases. Please use `hms_bootstrap_rrd.pl` utility to bootstrap the RRD databases. Usage:
```
$ perl hms_bootstrap_rrd.pl   
usage: hms_bootstrap_rrd.pl -d|--dir <RRD database directory>
```
The RRD database step is 1 minute. I removed some options from original `hms_bootstrap_rrd.py` to make it simplified.

4. Set up the system metrics poller. The poller completes collecting metrics and writing values to RRD databases in a running cycle. Usage:
```
$ perl hms_metrics_poller.pl 
usage: hms_metrics_poller.pl -d|--dir <RRD database directory>
```
The time period between each polling **MUST BE** 1 minute. I set up a simple cron job to run each minute to poll the metrics. This is the cron job:
```
* * * * * cd /export/home/ericlee/host-monitoring-station-solaris/src && /usr/bin/perl -I. hms_metrics_poller.pl --dir /mnt/exports/homelab/hms/sunblade100/rrd
```

5. Configure the HTTP service. In HMS for Solaris, I use Apache as the webserver and allow the webserver to trigger HMS for Solaris CGI program to render HTML and display the RRD graphs. The entire HTML layout is in the `hms.pl` CGI program. Users need to copy the `httpd.conf` that under `config/etc/apache/httpd.conf` to the target directory. In my Solaris 9, the default path is `/etc/apache/httpd.conf`. Please be aware, the `httpd.conf` I provided is working in Apache 1.x only, I believe HMS for Solaris can also work in Apache 2.x but the configuration file would need to be adjusted.

There are several sections that users need to configure to make web service work.

* Apache `mod_cgi` must be loaded
* CGI endpoint must be defined. For example:
```
ScriptAlias /hms "/export/home/ericlee/host-monitoring-station-solaris/src/hms.pl"
```
* CGI resources and environment variables must be defined. For example:
```
<Directory "/export/home/ericlee/host-monitoring-station-solaris/src">
    Options None
    AllowOverride None
    Order deny,allow
    Deny from all

    <Files "hms.pl">
        Order deny,allow
        Deny from all
        Allow from 127.0.0.1
        Allow from 192.168.1.0/24
    </Files>

    SetEnv HMS_RRD_DIR "/mnt/exports/homelab/hms/sunblade100/rrd"
    SetEnv HMS_RRD_GRAPH_DIR "/mnt/exports/homelab/hms/sunblade100/graph"
</Directory>

Alias /graph/ "/mnt/exports/homelab/hms/sunblade100/graph/"

<Directory "/mnt/exports/homelab/hms/sunblade100/graph">
    Options None
    AllowOverride None
    Order deny,allow
    Deny from all
    Allow from 127.0.0.1
    Allow from 192.168.1.0/24
</Directory>
```

Users can adjust those values accordingly to meet the system requirements.

6. Restart the Apache HTTP service:
```
$ sudo /etc/init.d/apache restart
```

Once the Apache HTTPD service started, users can access the metrics graph via <http://127.0.0.1:4080/hms>. The default graph size is 900 x 300 pixels and display last 8 hours metrics. Users can query the historical data and display different graph size by using different URL query parameters. This will be covered by following section. 

## HMS for Solaris CGI Program Query Parameters

HMS for Solaris CGI program supports 3 query parameters:

**size**: RRD graph size. The default one is **medium** size which is 900 x 300 pixels. There are also **small** and **large** which are 600 x 200 pixels and 1200 x 400 pixels. 

**start**: RRD query start timestamp. The default is **end-8h** which is past 8 hours from the current time.

**end**: RRD query end timestamp. The default is **now** which is the current time.

For more information about start and end keywords please read the [rrdgraph manual](https://oss.oetiker.ch/rrdtool/doc/rrdgraph.en.html#OPTIONS).

If start and / or end time span range from user input are not valid, HMS for Solaris will use the default values for start and end parameters.

## Metrics List

| Category | Metric Name | Unit | Description |
| --- | --- | --- | --- |
| OS | loadavg_1min | n/a | 1 min load average |
| OS | loadavg_5min | n/a | 5 min load average |
| OS | loadavg_15min | n/a | 15 min load average |
| OS | num_used_file_cache | count | number of occupied file cache objects |
| OS | num_total_procs | count | number of total processes |
| OS | num_context_switch | count/second | number of context switches per second |
| CPU | clock_speed | MHz | CPU current running frequency |
| Memory | memory_total | kB | total memory |
| Memory | memory_free | kB | free memory |
| Memory | swap_total | kB | total swap space |
| Memory | swap_free | kB | free swap space |
| Memory | major_page_faults | count/second | number of major page faults per second |
| Disk | reads | count/second | number of read I/Os per second |
| Disk | writes | count/second | number of write I/Os per second |
| Disk | nread | byte/second | number of bytes read per second |
| Disk | nwritten | byte/second | number of bytes written per second |
| Network | rbytes64 | byte/second | number of received bytes per second |
| Network | obytes64 | byte/second | number of transmitted bytes per second |
| Network | ierrors | count/second | number of input errors per second |
| Network | oerrors | count/second | number of output errors per second |
| Network | collisions | count/second | number of network collisions per second |

## Screenshots

![Screenshot](screenshots/hms-solaris-full-page.png)

## Known Limitations

* The CGI program uses fixed PNG filenames for all requests. Concurrent requests from different users querying different time ranges may overwrite each other's graphs.

## Change Log

```
0.0.1 - 12/27/2026
* initial commit

0.0.2 - 12/30/2026
* add explicit empty return to subroutine

0.0.3 - 01/01/2027
* issue #1 - handle invalid RRD graph parameters in CGI program
```
