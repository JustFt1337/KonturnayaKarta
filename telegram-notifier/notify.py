"""Send a Telegram notification from a local application."""

import argparse
import json
import os
import re
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen


def telegram_request(method, payload):
    token = os.environ.get("TELEGRAM_BOT_TOKEN", "").strip()
    if not re.fullmatch(r"[0-9]+:[A-Za-z0-9_-]+", token):
        raise ValueError("Set TELEGRAM_BOT_TOKEN to the token from BotFather.")

    request = Request(
        f"https://api.telegram.org/bot{token}/{method}",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urlopen(request, timeout=10) as response:
            result = json.load(response)
    except HTTPError as error:
        code = error.code
        error.close()
        raise RuntimeError(f"Telegram rejected {method} (HTTP {code}).") from None
    except (URLError, TimeoutError):
        raise RuntimeError("Could not reach the Telegram Bot API.") from None
    except ValueError:
        raise RuntimeError("Telegram returned an unreadable response.") from None

    if not isinstance(result, dict) or result.get("ok") is not True or "result" not in result:
        raise RuntimeError(f"Telegram did not confirm {method}.")
    return result["result"]


def send_notification(message):
    """Send plain text to the chat configured in TELEGRAM_CHAT_ID."""
    chat_id = os.environ.get("TELEGRAM_CHAT_ID", "").strip()
    if not chat_id:
        raise ValueError("Set TELEGRAM_CHAT_ID to the destination chat ID.")
    if not message.strip() or len(message) > 4096:
        raise ValueError("Provide a message between 1 and 4096 characters.")

    telegram_request("sendMessage", {"chat_id": chat_id, "text": message})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    send = commands.add_parser("send", help="send a plain-text notification")
    send.add_argument("message")
    commands.add_parser("chats", help="show chat IDs from recent messages to the bot")
    args = parser.parse_args()

    try:
        if args.command == "send":
            send_notification(args.message)
            print("Notification sent.")
        else:
            updates = telegram_request("getUpdates", {"allowed_updates": ["message"]})
            chat_ids = {update["message"]["chat"]["id"] for update in updates if "message" in update}
            if not chat_ids:
                print("No recent messages. Open your bot, press Start, and try again.")
            for chat_id in sorted(chat_ids):
                print(chat_id)
    except (ValueError, RuntimeError) as error:
        parser.exit(1, f"{error}\n")


if __name__ == "__main__":
    main()
