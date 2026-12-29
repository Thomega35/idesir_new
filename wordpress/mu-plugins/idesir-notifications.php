<?php
/**
 * Notifications Discord sans données personnelles.
 */

if (!defined('ABSPATH')) {
    exit;
}

function idesir_notification_message($kind) {
    $messages = array(
        'registration' => 'Un compte WordPress a été créé.',
        'give' => 'Un paiement Give a été enregistré.',
        'helloasso' => 'Une adhésion HelloAsso a été enregistrée.',
    );
    return $messages[$kind] ?? null;
}

function idesir_notification_queue($kind, $claim = null) {
    if (idesir_notification_message($kind) === null) {
        error_log('IDESIR notifications : type inconnu.');
        return;
    }

    if ($claim !== null && !add_option($claim, 'queued', '', false)) {
        if (get_option($claim, null) === null) {
            error_log('IDESIR notifications : impossible de réserver un événement.');
        }
        return;
    }

    $scheduled = wp_schedule_single_event(
        time() + 10,
        'idesir_send_notification',
        array($kind, wp_generate_uuid4(), 0),
        true
    );
    if ($scheduled !== true) {
        if ($claim !== null) {
            delete_option($claim);
        }
        error_log('IDESIR notifications : impossible de planifier un événement.');
    }
}

function idesir_registration_notification() {
    idesir_notification_queue('registration');
}
add_action('user_register', 'idesir_registration_notification', 10, 0);

function idesir_give_notification($payment_id, $new_status, $old_status) {
    if ($new_status === 'publish' && $old_status !== 'publish'
        && (is_int($payment_id) || is_string($payment_id)) && ctype_digit((string) $payment_id)) {
        idesir_notification_queue('give', 'idesir_discord_give_' . $payment_id);
    }
}
add_action('give_update_payment_status', 'idesir_give_notification', 100, 3);

function idesir_helloasso_notification($meta_id, $user_id, $meta_key, $value) {
    if ($meta_key === 'has_paid_cotisation_hello_asso_item_id'
        && (is_int($value) || is_string($value)) && ctype_digit((string) $value)
        && get_user_meta($user_id, 'has_paid_cotisation', true) === 'hello_asso') {
        idesir_notification_queue('helloasso', 'idesir_discord_helloasso_' . $value);
    }
}
add_action('added_user_meta', 'idesir_helloasso_notification', 100, 4);
add_action('updated_user_meta', 'idesir_helloasso_notification', 100, 4);

function idesir_send_notification($kind, $event_id, $attempt) {
    $message = idesir_notification_message($kind);
    if ($message === null) {
        error_log('IDESIR notifications : type inconnu.');
        return;
    }

    $url = get_option('idesir_discord_webhook_url');
    if (!is_string($url) || !preg_match('~\Ahttps://discord\.com/api/webhooks/[0-9]+/[A-Za-z0-9_-]+\z~D', $url)) {
        error_log('IDESIR notifications : webhook absent ou invalide.');
        return;
    }
    $response = wp_remote_post($url, array(
        'timeout' => 5,
        'redirection' => 0,
        'headers' => array('Content-Type' => 'application/json'),
        'body' => wp_json_encode(array('content' => $message, 'allowed_mentions' => array('parse' => array()))),
    ));
    if (!is_wp_error($response) && wp_remote_retrieve_response_code($response) >= 200
        && wp_remote_retrieve_response_code($response) < 300) {
        return;
    }
    error_log('IDESIR notifications : envoi Discord échoué.');
    if ($attempt < 5) {
        $scheduled = wp_schedule_single_event(
            time() + 60 * (2 ** $attempt),
            'idesir_send_notification',
            array($kind, $event_id, $attempt + 1),
            true
        );
        if ($scheduled !== true) {
            error_log('IDESIR notifications : impossible de planifier une nouvelle tentative.');
        }
    } else {
        error_log('IDESIR notifications : nouvelles tentatives épuisées.');
    }
}
add_action('idesir_send_notification', 'idesir_send_notification', 10, 3);
