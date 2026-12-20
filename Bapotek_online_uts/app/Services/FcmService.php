<?php

namespace App\Services;

use App\Models\User;
use Firebase\JWT\JWT;
use Illuminate\Support\Facades\Cache;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FcmService
{
    public static function kirimKeUser(?User $user, string $judul, string $isi): void
    {
        if (! $user || empty($user->fcm_token)) {
            return;
        }

        $credPath = storage_path('app/apotek-sugeng-firebase-adminsdk-fbsvc-c0a3f547b4.json');
        if (! file_exists($credPath)) {
            return;
        }

        try {
            $cred = json_decode((string) file_get_contents($credPath), true);
            $projectId = $cred['project_id'] ?? '';
            if ($projectId === '') {
                return;
            }

            $accessToken = self::ambilAccessToken($cred);
            if ($accessToken === '') {
                return;
            }

            Http::withToken($accessToken)
                ->withOptions(['curl' => [CURLOPT_IPRESOLVE => CURL_IPRESOLVE_V4]])
                ->timeout(10)
                ->post("https://fcm.googleapis.com/v1/projects/{$projectId}/messages:send", [
                    'message' => [
                        'token' => $user->fcm_token,
                        'notification' => [
                            'title' => $judul,
                            'body' => $isi,
                        ],
                        'android' => [
                            'priority' => 'high',
                        ],
                    ],
                ]);
        } catch (\Throwable $e) {
            Log::warning('FCM gagal dikirim: ' . $e->getMessage());
        }
    }

    protected static function ambilAccessToken(array $cred): string
    {
        return (string) Cache::remember('fcm_access_token', 3000, function () use ($cred) {
            $now = time();
            $jwt = JWT::encode([
                'iss' => $cred['client_email'],
                'scope' => 'https://www.googleapis.com/auth/firebase.messaging',
                'aud' => 'https://oauth2.googleapis.com/token',
                'iat' => $now,
                'exp' => $now + 3600,
            ], $cred['private_key'], 'RS256');

            $res = Http::asForm()
                ->withOptions(['curl' => [CURLOPT_IPRESOLVE => CURL_IPRESOLVE_V4]])
                ->timeout(10)->post('https://oauth2.googleapis.com/token', [
                'grant_type' => 'urn:ietf:params:oauth:grant-type:jwt-bearer',
                'assertion' => $jwt,
            ]);

            return (string) ($res->json('access_token') ?? '');
        });
    }
}
