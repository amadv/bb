#!/usr/bin/perl
use strict;
use warnings;
use IO::Socket::INET;

my $dir = './build';
my $port = 8080;

# Check that the build directory exists
if (!-d $dir) {
    die "Directory $dir does not exist\n";
}

my %mime = (
    html => 'text/html; charset=utf-8',
    htm  => 'text/html; charset=utf-8',
    css  => 'text/css',
    js   => 'application/javascript',
    json => 'application/json',
    xml  => 'application/xml',
    rss  => 'application/rss+xml',
    png  => 'image/png',
    jpg  => 'image/jpeg',
    jpeg => 'image/jpeg',
    gif  => 'image/gif',
    svg  => 'image/svg+xml',
    ico  => 'image/x-icon',
    txt  => 'text/plain; charset=utf-8',
    md   => 'text/markdown',
    pdf  => 'application/pdf',
    zip  => 'application/zip',
    gz   => 'application/gzip',
    mp3  => 'audio/mpeg',
    mp4  => 'video/mp4',
    webm => 'video/webm',
    otf  => 'font/otf',
    woff => 'font/woff',
    woff2=> 'font/woff2',
);

sub mime_type {
    my $path = shift;
    my $ext  = (split /\./, $path)[-1] // '';
    return $mime{lc $ext} // 'application/octet-stream';
}

sub handle_request {
    my ($conn) = @_;

    my $request = <$conn>;
    return unless defined $request;
    $request =~ s/\r?\n$//;

    # Read remaining headers (we don't need them, but consume them)
    while (<$conn>) {
        last if /^\r?$/;
    }

    my ($method, $path) = split(' ', $request);

    unless ($method && $path) {
        close $conn;
        return;
    }

    # Only handle GET and HEAD
    unless ($method eq 'GET' || $method eq 'HEAD') {
        print $conn "HTTP/1.0 405 Method Not Allowed\r\n";
        print $conn "Content-Length: 0\r\n";
        print $conn "Allow: GET, HEAD\r\n\r\n";
        close $conn;
        return;
    }

    # Decode URL and resolve path
    $path =~ s/\+/ /g;
    $path =~ s/%([0-9A-Fa-f]{2})/chr(hex($1))/eg;
    $path =~ s/\?.*//;  # strip query string

    # Prevent directory traversal
    if ($path =~ /\.\./) {
        print $conn "HTTP/1.0 400 Bad Request\r\n";
        print $conn "Content-Length: 0\r\n\r\n";
        close $conn;
        return;
    }

    # Default to index.html for directories
    if ($path =~ m|/$|) {
        $path .= 'index.html';
    }

    my $file = "$dir$path";
    if ($file ne $dir && !-f $file) {
        # Try index.html for paths without trailing slash that are directories
        if (-d $file) {
            $file .= '/index.html';
        }
    }

    if (!-f $file) {
        print $conn "HTTP/1.0 404 Not Found\r\n";
        print $conn "Content-Type: text/html; charset=utf-8\r\n";
        print $conn "Content-Length: 52\r\n\r\n";
        print $conn "<html><body><h1>404 Not Found</h1></body></html>\n";
        close $conn;
        return;
    }

    open my $fh, '<:raw', $file or do {
        print $conn "HTTP/1.0 500 Internal Server Error\r\n";
        print $conn "Content-Length: 0\r\n\r\n";
        close $conn;
        return;
    };

    my $content  = do { local $/; <$fh> };
    close $fh;

    my $mime = mime_type($file);

    print $conn "HTTP/1.0 200 OK\r\n";
    print $conn "Content-Type: $mime\r\n";
    print $conn "Content-Length: " . length($content) . "\r\n";
    print $conn "Connection: close\r\n\r\n";

    # HEAD requests don't send body
    if ($method ne 'HEAD') {
        print $conn $content;
    }

    close $conn;
}

my $server = IO::Socket::INET->new(
    LocalPort => $port,
    Type      => SOCK_STREAM,
    Reuse     => 1,
    Listen    => 5,
) or die "Failed to start server: $!\n";

print "Serving on http://localhost:$port\n";

while (my $conn = $server->accept()) {
    handle_request($conn);
}

close $server;
