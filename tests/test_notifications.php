<?php
define('ABSPATH', '/test/');
$actions = array();
$options = array();
$events = array();
$user_meta = array();
$requests = array();
$response = array('code' => 204);
$schedule_succeeds = true;
$uuid = 0;

function add_action($name, $function, $priority, $arguments) {
    global $actions;
    $actions[$name][] = $function;
}
function add_option($name, $value, $deprecated = '', $autoload = null) {
    global $options;
    if (array_key_exists($name, $options)) {
        return false;
    }
    $options[$name] = $value;
    return true;
}
function delete_option($name) {
    global $options;
    unset($options[$name]);
}
function get_option($name, $default = false) {
    global $options;
    return $options[$name] ?? $default;
}
function get_user_meta($id, $key, $single) {
    global $user_meta;
    return $user_meta[$id][$key] ?? '';
}
function wp_generate_uuid4() {
    global $uuid;
    return 'event-' . ++$uuid;
}
function wp_schedule_single_event($time, $hook, $args, $wp_error) {
    global $events, $schedule_succeeds;
    if (!$schedule_succeeds) {
        return false;
    }
    $events[] = array($time, $hook, $args);
    return true;
}
function wp_json_encode($value) {
    return json_encode($value);
}
function wp_remote_post($url, $args) {
    global $requests, $response;
    $requests[] = array($url, $args);
    return $response;
}
function wp_remote_retrieve_response_code($result) {
    return $result['code'];
}
function is_wp_error($value) {
    return false;
}
function check($condition, $message) {
    if (!$condition) {
        throw new RuntimeException($message);
    }
}

require __DIR__ . '/../wordpress/mu-plugins/idesir-notifications.php';

idesir_registration_notification();
check(count($events) === 1 && $events[0][2][0] === 'registration', 'Account creation not queued');
check(count($events[0][2]) === 3 && !in_array('user@example.test', $events[0][2], true), 'Personal data queued');

idesir_give_notification(12, 'pending', 'new');
idesir_give_notification(12, 'publish', 'pending');
idesir_give_notification(12, 'publish', 'pending');
check(count($events) === 2, 'Give notification missing or duplicated');

$user_meta[5]['has_paid_cotisation'] = 'hello_asso';
idesir_helloasso_notification(1, 5, 'has_paid_cotisation_hello_asso_item_id', 34);
idesir_helloasso_notification(1, 5, 'has_paid_cotisation_hello_asso_item_id', 34);
idesir_helloasso_notification(1, 6, 'has_paid_cotisation_hello_asso_item_id', 35);
check(count($events) === 3, 'HelloAsso notification missing, duplicated or unverified');

$options['idesir_discord_webhook_url'] = 'https://discord.com/api/webhooks/123/fake';
idesir_send_notification('registration', 'event-test', 0);
$payload = json_decode($requests[0][1]['body'], true);
check($payload === array('content' => 'Un compte WordPress a été créé.', 'allowed_mentions' => array('parse' => array())), 'Unexpected payload');
check($requests[0][1]['redirection'] === 0, 'Webhook redirects enabled');

$options['idesir_discord_webhook_url'] = 'https://example.test/invalid';
idesir_send_notification('registration', 'event-invalid', 0);
check(count($requests) === 1, 'Invalid webhook was contacted');
$options['idesir_discord_webhook_url'] = 'https://discord.com/api/webhooks/123/fake';
$response = array('code' => 503);
idesir_send_notification('registration', 'event-test', 0);
check(count($events) === 4 && $events[3][2] === array('registration', 'event-test', 1), 'Failed notification not retried');
$schedule_succeeds = false;
idesir_give_notification(99, 'publish', 'pending');
check(!isset($options['idesir_discord_give_99']), 'Failed scheduling did not release claim');
echo "Notifications : tests réussis.\n";
