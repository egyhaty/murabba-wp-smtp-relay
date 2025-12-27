# Murabba WP SMTP Relay

A small DevOps tool to enforce outgoing WordPress emails to use a central SMTP relay across all cPanel accounts, while respecting sites that already use their own SMTP plugins.

Built and used in production at Murabba Hosting.

## Features

- Scans all `/home/*` accounts for WordPress installations.
- Deploys a must-use plugin (`mu-plugin`) that:
  - Forces `wp_mail()` to use a central SMTP relay.
  - Automatically sets a sensible `From` address based on the site domain.
- Skips sites with known SMTP plugins active (WP Mail SMTP, Post SMTP, etc.).
- Cron-friendly deployment script for daily automatic coverage.
- Safe backups of any existing `smtp-relay.php` per site.[web:102][web:107]

## SMTP relay configuration

By default, this project targets `smtp-out.murabba.com` on port `587` with TLS and no authentication.  
You can change this in `smtp-relay.php`:

$phpmailer->Host = 'smtp-out.murabba.com';
$phpmailer->Port = 587;
$phpmailer->SMTPSecure = 'tls';
$phpmailer->SMTPAuth = false;

You can also adapt it to any other SMTP relay (SendGrid, Mailgun, SES, etc.) by editing `smtp-relay.php`:

$phpmailer->Host = 'YOUR_SMTP_HOST';
$phpmailer->Port = YOUR_SMTP_PORT; // e.g. 587 or 465
$phpmailer->SMTPSecure = 'tls'; // or 'ssl' or '' (none)
$phpmailer->SMTPAuth = true; // true if your relay requires auth
$phpmailer->Username = 'SMTP_USERNAME'; // only if SMTPAuth = true
$phpmailer->Password = 'SMTP_PASSWORD'; // only if SMTPAuth = true

This makes the tool reusable for any hosting environment where you need to enforce a central SMTP relay for all WordPress sites on the server.

## Requirements

- Root access (cPanel/WHM server).
- Bash shell.
- Optional but recommended: `wp-cli` available in `$PATH`.
