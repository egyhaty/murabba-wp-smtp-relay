<?php
/**
 * Plugin Name: Murabba SMTP Relay Configuration
 * Description: Force WordPress to send all emails via smtp-out.murabba.com when no other SMTP plugin is active.
 * Version: 1.3.0
 * Author: Murabba Hosting
 * Author URI: https://murabba.com.sa
 */

if (!defined('ABSPATH')) {
    exit('Access denied');
}

/**
 * Check if any known SMTP plugin is active.
 *
 * This prevents overriding SMTP settings configured by the site owner.
 *
 * @return bool
 */
function murabba_has_smtp_plugin_active() {
    $smtp_indicators = array(
        'WPMS_ON',               // WP Mail SMTP
        'POST_SMTP_DEFINED',     // Post SMTP
        'Easy_WP_SMTP',          // Easy WP SMTP
        'SENDGRID_API_KEY',      // SendGrid
        'MAILGUN_API_KEY',       // Mailgun
    );

    foreach ($smtp_indicators as $constant) {
        if (defined($constant)) {
            return true;
        }
    }

    if (!function_exists('is_plugin_active')) {
        include_once ABSPATH . 'wp-admin/includes/plugin.php';
    }

    if (function_exists('is_plugin_active')) {
        $smtp_plugins = array(
            'wp-mail-smtp/wp-mail-smtp.php',
            'post-smtp/postman-smtp.php',
            'post-smtp/postsmtp.php',
            'easy-wp-smtp/easy-wp-smtp.php',
            'smtp-mailer/main.php',
            'sendinblue-newsletters/sendinblue.php',
        );

        foreach ($smtp_plugins as $plugin) {
            if (is_plugin_active($plugin)) {
                return true;
            }
        }
    }

    return false;
}

// Attach SMTP config only if no other SMTP plugin is active.
if (!murabba_has_smtp_plugin_active()) {
    add_action('phpmailer_init', 'murabba_force_smtp_relay', 10, 1);
}

/**
 * Configure PHPMailer to use Murabba SMTP relay.
 *
 * @param PHPMailer $phpmailer PHPMailer instance.
 * @return void
 */
function murabba_force_smtp_relay($phpmailer) {
    // Blog name for the FromName field.
    if (function_exists('get_bloginfo')) {
        $blog_name = get_bloginfo('name');
    } else {
        $blog_name = 'WordPress';
    }

    // Determine site URL.
    if (function_exists('get_option')) {
        $site_url = get_option('siteurl', '');
    } else {
        $site_url = '';
    }

    // Extract primary domain.
    $primary_domain = '';
    if (!empty($site_url)) {
        $parsed = parse_url($site_url);
        if (!empty($parsed['host'])) {
            $primary_domain = $parsed['host'];
        }
    }

    // Fallback to HTTP_HOST when necessary.
    if (empty($primary_domain) && !empty($_SERVER['HTTP_HOST'])) {
        if (function_exists('sanitize_text_field')) {
            $primary_domain = sanitize_text_field($_SERVER['HTTP_HOST']);
        } else {
            $primary_domain = $_SERVER['HTTP_HOST'];
        }
    }

    // Normalize domain (lowercase, remove www and port).
    $primary_domain = strtolower($primary_domain);
    if (strpos($primary_domain, 'www.') === 0) {
        $primary_domain = substr($primary_domain, 4);
    }
    $primary_domain = preg_replace('/:\d+$/', '', $primary_domain);

    // Validate domain or use safe fallback.
    if (function_exists('filter_var')) {
        $valid = filter_var($primary_domain, FILTER_VALIDATE_DOMAIN, FILTER_FLAG_HOSTNAME);
        if ($valid === false || empty($valid)) {
            $primary_domain = 'noreply.local';
        }
    } elseif (empty($primary_domain)) {
        $primary_domain = 'noreply.local';
    }

    // SMTP relay configuration.
    $phpmailer->isSMTP();
    $phpmailer->Host       = 'smtp-out.murabba.com';
    $phpmailer->Port       = 587;
    $phpmailer->SMTPSecure = 'tls';
    $phpmailer->SMTPAuth   = false;

    // From address – يمكنك لاحقًا تثبيتها على دومين واحد لو رغبت.
    $phpmailer->From     = 'noreply@' . $primary_domain;
    $phpmailer->FromName = $blog_name;
}

