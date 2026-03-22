#! perl
use strict;
use warnings;

# Test that prompt() handles array ref defaults (e.g., curlargs '=s@')
# without stringifying them as ARRAY(0x...).
# See: https://github.com/Perl-Toolchain-Gang/Test-Smoke/issues/9

use Test::More;

use File::Temp qw( tempdir );
use File::Spec::Functions qw( catfile );

BEGIN { use_ok('Test::Smoke::App::ConfigSmoke') }
BEGIN { use_ok('Test::Smoke::App::Options') }

my $tmpdir = tempdir( CLEANUP => 1 );
my $configfile = catfile($tmpdir, 'smokecurrent_config');

sub make_app {
    my (%config) = @_;
    $config{ddir} //= $tmpdir;

    # Write a config file
    open(my $fh, '>', $configfile) or die "Cannot create config: $!";
    require Data::Dumper;
    local $Data::Dumper::Terse = 1;
    print {$fh} "\$conf = " . Data::Dumper::Dumper(\%config) . ";\n";
    close($fh);

    # Build a ConfigSmoke with --usedft (use defaults, no STDIN)
    local @ARGV = ('--usedft', '--config', $configfile);
    return Test::Smoke::App::ConfigSmoke->new(
        Test::Smoke::App::Options->configsmoke_config(),
    );
}

sub capture_prompt {
    my ($app, $option) = @_;

    my $output = '';
    open(my $oldout, '>&', \*STDOUT) or die "Cannot dup STDOUT: $!";
    close(STDOUT);
    open(STDOUT, '>', \$output) or die "Cannot redirect STDOUT: $!";

    my $result = $app->prompt($option);

    close(STDOUT);
    open(STDOUT, '>&', $oldout) or die "Cannot restore STDOUT: $!";

    return ($result, $output);
}

# Test 1: empty array ref default (curlargs with no prior config)
{
    my $app = make_app();
    my $option = Test::Smoke::App::Options::curlargs();
    my ($result, $output) = capture_prompt($app, $option);

    is(ref($result), 'ARRAY', 'empty curlargs: returns array ref');
    is_deeply($result, [], 'empty curlargs: empty array');
    unlike($output, qr/ARRAY\(0x/i, 'empty curlargs: no ARRAY(0x...) in output');
}

# Test 2: non-empty array ref from config
{
    my $app = make_app(curlargs => ['--insecure', '--compressed']);
    my $option = Test::Smoke::App::Options::curlargs();
    my ($result, $output) = capture_prompt($app, $option);

    is(ref($result), 'ARRAY', 'non-empty curlargs: returns array ref');
    is_deeply(
        $result,
        ['--insecure', '--compressed'],
        'non-empty curlargs: preserves values'
    );
    unlike($output, qr/ARRAY\(0x/i, 'non-empty curlargs: no ARRAY(0x...) in output');
}

# Test 3: scalar option still works (regression check)
{
    my $app = make_app();
    my $option = Test::Smoke::App::Options::curlbin();
    my ($result, $output) = capture_prompt($app, $option);

    ok(!ref($result), 'scalar curlbin: returns scalar');
    unlike($output, qr/ARRAY\(0x/i, 'scalar curlbin: no ARRAY(0x...)');
}

done_testing();
