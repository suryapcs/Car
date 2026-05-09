<?php
function sendSuccess($data = [], string $message = 'Success', int $code = 200): void {
    http_response_code($code);
    echo json_encode(['status' => true, 'message' => $message, 'data' => $data]);
    exit;
}

function sendError(string $message = 'Error', int $code = 400, $data = null): void {
    http_response_code($code);
    $res = ['status' => false, 'message' => $message];
    if ($data !== null) $res['data'] = $data;
    echo json_encode($res);
    exit;
}

function getBody(): array {
    $raw = file_get_contents('php://input');
    $json = json_decode($raw, true);
    return $json ?? $_POST;
}

function notifyUser(mysqli $db, int $userId, string $title, string $message, string $type = 'general'): void {
    $stmt = $db->prepare("INSERT INTO notifications (user_id, title, message, type) VALUES (?, ?, ?, ?)");
    $stmt->bind_param('isss', $userId, $title, $message, $type);
    $stmt->execute();
    $stmt->close();
}
