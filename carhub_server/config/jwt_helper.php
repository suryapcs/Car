<?php
class JWTHelper {
    private static $secret = 'CarHub@Secret#2024$Key!ChangeInProduction';
    private static $expiry = 86400 * 30; // 30 days

    public static function encode(array $payload): string {
        $payload['iat'] = time();
        $payload['exp'] = time() + self::$expiry;

        $header  = self::base64url(json_encode(['typ' => 'JWT', 'alg' => 'HS256']));
        $payload = self::base64url(json_encode($payload));
        $sig     = self::base64url(hash_hmac('sha256', "$header.$payload", self::$secret, true));

        return "$header.$payload.$sig";
    }

    public static function decode(string $token): ?array {
        $parts = explode('.', $token);
        if (count($parts) !== 3) return null;

        [$header, $payload, $sig] = $parts;
        $validSig = self::base64url(hash_hmac('sha256', "$header.$payload", self::$secret, true));

        if (!hash_equals($validSig, $sig)) return null;

        $data = json_decode(base64_decode(strtr($payload, '-_', '+/')), true);
        if (!$data) return null;

        if (isset($data['exp']) && $data['exp'] < time()) return null;

        return $data;
    }

    public static function getFromRequest(): ?array {
        $headers = getallheaders();
        $auth = $headers['Authorization'] ?? $headers['authorization'] ?? '';
        if (str_starts_with($auth, 'Bearer ')) {
            return self::decode(substr($auth, 7));
        }
        return null;
    }

    public static function requireAuth(): array {
        $user = self::getFromRequest();
        if (!$user) {
            http_response_code(401);
            echo json_encode(['status' => false, 'message' => 'Unauthorized. Please login.']);
            exit;
        }
        return $user;
    }

    public static function requireRole(string|array $role): array {
        $user = self::requireAuth();
        $roles = is_array($role) ? $role : [$role];
        if (!in_array($user['role'], $roles)) {
            http_response_code(403);
            echo json_encode(['status' => false, 'message' => 'Forbidden. Insufficient privileges.']);
            exit;
        }
        return $user;
    }

    private static function base64url(string $data): string {
        return rtrim(strtr(base64_encode($data), '+/', '-_'), '=');
    }
}
