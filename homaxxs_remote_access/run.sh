#!/usr/bin/env sh
set -e

HOMAXXS_API="https://homaxxs-server.fly.dev"
TOKEN_CACHE="/data/tunnel_token"
OPTIONS_FILE="/data/options.json"

# ── Read account token from HA options ─────────────────────────────────────
ACCOUNT_TOKEN="$(jq -r '.account_token' "${OPTIONS_FILE}")"
if [ -z "${ACCOUNT_TOKEN}" ] || [ "${ACCOUNT_TOKEN}" = "null" ]; then
    echo "[homaxxs] ERROR: account_token not set in add-on options."
    exit 1
fi

# ── Fetch tunnel token (use cache if available) ─────────────────────────────
if [ ! -f "${TOKEN_CACHE}" ]; then
    echo "[homaxxs] Fetching tunnel token from Homaxxs server..."
    ATTEMPT=0
    MAX_ATTEMPTS=12   # 12 × 5s = 60s max wait for tunnel provisioning
    while [ "${ATTEMPT}" -lt "${MAX_ATTEMPTS}" ]; do
        RESPONSE="$(curl -sf \
            -H "Authorization: Bearer ${ACCOUNT_TOKEN}" \
            "${HOMAXXS_API}/v1/tunnel" || true)"
        HTTP_CODE="$(curl -so /dev/null -w '%{http_code}' \
            -H "Authorization: Bearer ${ACCOUNT_TOKEN}" \
            "${HOMAXXS_API}/v1/tunnel" 2>/dev/null || echo 000)"

        if [ "${HTTP_CODE}" = "200" ]; then
            TUNNEL_TOKEN="$(echo "${RESPONSE}" | jq -r '.tunnel_token')"
            if [ -n "${TUNNEL_TOKEN}" ] && [ "${TUNNEL_TOKEN}" != "null" ]; then
                echo "${TUNNEL_TOKEN}" > "${TOKEN_CACHE}"
                echo "[homaxxs] Tunnel token cached."
                break
            fi
        elif [ "${HTTP_CODE}" = "202" ]; then
            echo "[homaxxs] Tunnel still provisioning, retrying in 5s... (${ATTEMPT}/${MAX_ATTEMPTS})"
        else
            echo "[homaxxs] Unexpected response ${HTTP_CODE}, retrying in 5s..."
        fi

        ATTEMPT=$((ATTEMPT + 1))
        sleep 5
    done

    if [ ! -f "${TOKEN_CACHE}" ]; then
        echo "[homaxxs] ERROR: Failed to obtain tunnel token after ${MAX_ATTEMPTS} attempts."
        exit 1
    fi
fi

TUNNEL_TOKEN="$(cat "${TOKEN_CACHE}")"

# ── Run cloudflared ──────────────────────────────────────────────────────────
echo "[homaxxs] Starting cloudflared tunnel..."
exec cloudflared tunnel --no-autoupdate run --token "${TUNNEL_TOKEN}"
