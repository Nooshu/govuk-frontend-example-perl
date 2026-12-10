# Perl dependencies for the GOV.UK Frontend example.
# Install into ./local with: cpanm --installdeps -L local --notest .

requires 'perl', '5.034';
requires 'Mojolicious', '9.0';
requires 'Crypt::URandom', '0.36';

# Optional: Brotli compression (gzip always available via core IO::Compress::Gzip).
# recommends 'IO::Compress::Brotli';

on test => sub {
  requires 'Test::More', '1.302';
};
