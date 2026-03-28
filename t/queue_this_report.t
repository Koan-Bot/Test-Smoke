#! perl -w
use strict;
use Test::More;

use File::Temp qw< tempdir >;
use Test::Smoke::Poster;

my $tempdir = tempdir(CLEANUP => 1);

# Test: queue_this_report returns 0 when qfile is undef (issue #11)
{
    my $poster = Test::Smoke::Poster::Base->new(
        ddir        => $tempdir,
        jsnfile     => 'mktest.jsn',
        smokedb_url => 'http://localhost/report',
        v           => 0,
    );
    isa_ok($poster, 'Test::Smoke::Poster::Base');

    local $Test::Smoke::LogMixin::USE_TIMESTAMP = 0;
    open(my $out, '>', \my $outbuffer);
    my $old_out = select($out);

    my $result = eval { $poster->queue_this_report() };
    my $err = $@;

    select($old_out);

    is($err, '', "queue_this_report with undef qfile does not die");
    is($result, 0, "queue_this_report returns 0 when qfile is undef");
    like(
        $outbuffer || '',
        qr/No qfile configured/,
        "warns about missing qfile"
    );
}

# Test: queue_this_report returns 0 when qfile is empty string
{
    my $poster = Test::Smoke::Poster::Base->new(
        ddir        => $tempdir,
        jsnfile     => 'mktest.jsn',
        smokedb_url => 'http://localhost/report',
        qfile       => '',
        v           => 0,
    );

    local $Test::Smoke::LogMixin::USE_TIMESTAMP = 0;
    open(my $out, '>', \my $outbuffer);
    my $old_out = select($out);

    my $result = eval { $poster->queue_this_report() };
    my $err = $@;

    select($old_out);

    is($err, '', "queue_this_report with empty qfile does not die");
    is($result, 0, "queue_this_report returns 0 when qfile is empty");
}

done_testing();
