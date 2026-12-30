import asyncio, os, sys
from telethon import TelegramClient
from telethon.sessions import StringSession
async def main():
    client = TelegramClient(StringSession(os.environ['TELEGRAM_SESSION']),
        int(os.environ['TELEGRAM_API_ID']), os.environ['TELEGRAM_API_HASH'])
    await client.connect()
    raw = os.environ['TELEGRAM_CHAT_ID'].strip()
    try:
        target = await client.get_input_entity(int(raw) if raw.lstrip('-').isdigit() else raw)
    except Exception:
        await client.get_dialogs()
        target = await client.get_input_entity(int(raw))
    apk = sys.argv[1] if len(sys.argv) > 1 else 'rentledger-1.3.0.apk'
    caption = 'دفتر الإيجار rentledger 1.3.0+6 — Muse'
    sent = await client.send_file(target, apk, caption=caption)
    print('sent rentledger APK', sent.id, caption)
    keep = sent.id
    old = []
    async for msg in client.iter_messages(target, limit=300):
        text = msg.message or ''
        if msg.id != keep and msg.document is not None and 'rentledger' in text.lower():
            old.append(msg.id)
    print('old rentledger APKs', old)
    if old:
        await client.delete_messages(target, old)
    remaining = []
    async for msg in client.iter_messages(target, limit=300):
        text = msg.message or ''
        if msg.document is not None and 'rentledger' in text.lower():
            remaining.append(msg.id)
    print('rentledger APKs remaining', remaining)
    await client.disconnect()
    return 0 if remaining == [keep] else 1
raise SystemExit(asyncio.run(main()))
