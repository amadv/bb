#!/usr/bin/perl
use strict;
use warnings;
use YAML::XS qw(LoadFile);
use Text::Markdown qw(markdown);
use File::Find;
use File::Path qw(make_path);
use File::Copy qw(copy);
use File::Spec;
use File::Basename qw(dirname);
use Time::Piece;
use HTML::Entities qw(encode_entities);

# ── helpers ──────────────────────────────────────────────────────────────────

sub slurp {
    my $path = shift;
    open my $fh, '<:encoding(UTF-8)', $path or die "Can't read $path: $!";
    local $/;
    <$fh>;
}

sub write_file {
    my ($path, $content) = @_;
    open my $fh, '>:encoding(UTF-8)', $path or die "Can't write $path: $!";
    print $fh $content;
    close $fh;
}

sub replace_title {
    my ($header, $title) = @_;
    $header =~ s/<title>\{\{TITLE\}\}<\/title>/<title>$title<\/title>/;
    return $header;
}

sub must_read {
    my $path = shift;
    return slurp($path);
}

# ── process markdown directory ──────────────────────────────────────────────

sub must_process {
    my ($input_dir, $output_dir, $header, $footer) = @_;
    my @posts;

    find({
        wanted => sub {
            my $path = $File::Find::name;
            return if -d $path;
            return unless $path =~ /\.md$/;

            my $content = slurp($path);
            my @lines = split(/\n/, $content);

            # title from first line (# Title)
            my $title = 'Untitled';
            if (@lines && $lines[0] =~ /^#\s+(.+)/) {
                $title = $1;
            }

            # date from third line
            my $date = localtime;
            if (@lines > 2) {
                (my $raw = $lines[2]) =~ s/^\s+|\s+$//g;
                eval { $date = Time::Piece->strptime($raw, '%Y-%m-%d') };
            }

            my $html = markdown($content);

            # relative path without .md
            (my $rel = $path) =~ s/^\Q$input_dir\E\/?//;
            $rel =~ s/\.md$//;

            my $dest_dir = File::Spec->catdir($output_dir, $rel);
            make_path($dest_dir);

            my $page = replace_title($header, $title) . $html . $footer;
            write_file(File::Spec->catfile($dest_dir, 'index.html'), $page);

            push @posts, {
                title   => $title,
                date    => $date,
                link    => "$rel/",
                content => $html,
            };
        },
        no_chdir => 1,
    }, $input_dir);

    return @posts;
}

# ── index page ──────────────────────────────────────────────────────────────

sub gen_index {
    my ($posts, $cfg, $header, $footer) = @_;
    my $raw   = must_read($cfg->{files}{root_index});
    my $title = 'Index';
    if ($raw =~ /^#\s+(.+)/m) {
        $title = $1;
    }
    my $html   = markdown($raw);
    my $buf    = replace_title($header, $title) . $html;
    my $pcount = $cfg->{misc}{post_count};

    $buf .= "<ul class=\"posts\">\n";
    my $n = 0;
    for my $p (@$posts) {
        last if $n >= $pcount;
        $buf .= sprintf(
            "<li><span>%s</span><a href='/%s/%s'>%s</a></li>\n",
            $p->{date}->strftime('%Y-%m-%d'),
            $cfg->{directories}{posts},
            $p->{link},
            $p->{title},
        );
        $n++;
    }
    $buf .= "</ul>\n<p><a href='/posts'>View all posts \x{2192}</a></p>\n";
    $buf .= $footer;

    my $out = File::Spec->catfile($cfg->{directories}{output}, 'index.html');
    write_file($out, $buf);
}

# ── posts list page ─────────────────────────────────────────────────────────

sub gen_posts_list {
    my ($posts, $cfg, $header, $footer) = @_;

    my $raw   = must_read($cfg->{files}{posts_index});
    my $title = 'All Posts';
    if ($raw =~ /^#\s+(.+)/m) {
        $title = $1;
    }
    my $html = markdown($raw);
    my $buf  = replace_title($header, $title) . $html;

    $buf .= "<ul class=\"posts\">\n";
    for my $p (@$posts) {
        $buf .= sprintf(
            "<li><span>%s</span><a href='/%s/%s'>%s</a></li>\n",
            $p->{date}->strftime('%Y-%m-%d'),
            $cfg->{directories}{posts},
            $p->{link},
            $p->{title},
        );
    }
    $buf .= "</ul>\n";
    $buf .= $footer;

    my $out = File::Spec->catfile($cfg->{directories}{output}, 'posts', 'index.html');
    make_path(File::Spec->catdir($cfg->{directories}{output}, 'posts'));
    write_file($out, $buf);
}

# ── RSS feed ────────────────────────────────────────────────────────────────

sub gen_rss {
    my ($posts, $cfg) = @_;

    my $items = '';
    for my $p (@$posts) {
        my $link = sprintf '%s/%s/%s',
            $cfg->{site_url},
            $cfg->{directories}{posts},
            $p->{link};
        $items .= sprintf qq{    <item>\n      <title>%s</title>\n      <link>%s</link>\n      <description>%s</description>\n      <pubDate>%s</pubDate>\n    </item>\n},
            encode_entities($p->{title}),
            encode_entities($link),
            encode_entities($p->{content}),
            $p->{date}->strftime('%a, %d %b %Y %H:%M:%S %z');
    }

    my $xml = sprintf qq{<?xml version="1.0" encoding="UTF-8"?>\n<rss version="2.0">\n  <channel>\n    <title>%s RSS Feed</title>\n    <link>%s</link>\n    <description>RSS Feed for %s</description>\n    <author>%s</author>\n%s  </channel>\n</rss>\n},
        encode_entities($cfg->{site_name}),
        encode_entities($cfg->{site_url}),
        encode_entities($cfg->{site_name}),
        encode_entities($cfg->{author_name}),
        $items;

    write_file($cfg->{files}{rss}, $xml);
}

# ── copy static directory ───────────────────────────────────────────────────

sub copy_dir {
    my ($src, $dest) = @_;

    find({
        wanted => sub {
            my $path = $File::Find::name;
            return if -d $path;

            (my $rel = $path) =~ s/^\Q$src\E\/?//;
            my $dest_path = File::Spec->catfile($dest, $rel);
            make_path(dirname($dest_path));
            copy($path, $dest_path) or die "copy $path -> $dest_path: $!";
        },
        no_chdir => 1,
    }, $src);
}

# ── main ────────────────────────────────────────────────────────────────────

sub main {
    my $cfg = LoadFile('_config.yml');

    make_path($cfg->{directories}{posts_output}) unless -d $cfg->{directories}{posts_output};
    make_path($cfg->{directories}{pages_output}) unless -d $cfg->{directories}{pages_output};

    my $header = must_read($cfg->{files}{header});
    my $footer = must_read($cfg->{files}{footer});

    my @posts = must_process($cfg->{directories}{posts}, $cfg->{directories}{posts_output}, $header, $footer);
    my @pages = must_process($cfg->{directories}{pages}, $cfg->{directories}{pages_output}, $header, $footer);

    # sort posts by date descending
    @posts = sort { $b->{date}->epoch <=> $a->{date}->epoch } @posts;

    gen_index(\@posts, $cfg, $header, $footer);
    gen_posts_list(\@posts, $cfg, $header, $footer);
    copy_dir($cfg->{directories}{public}, $cfg->{directories}{output});
    gen_rss(\@posts, $cfg);

    print "Site generated in: $cfg->{directories}{output}\n";
}

main();
