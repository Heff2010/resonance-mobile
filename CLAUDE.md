# Working on Resonance mobile

This is the phone app (Flutter, iPhone and Android) for Resonance. It's a
public repo; the engine and Jellyfin plugin live in the private
`Heff2010/resonance` repo, whose `docs/GAMEPLAN.md` and
`plugins/jellyfin/GATEWAY.md` describe the plan and the `/Resonance/...`
endpoints this app calls.

## Who you're working for

The owner (GitHub: Heff2010) is a desktop engineer, not a software engineer.
Explain things in plain language, give exact taps and clicks, and don't ask
them to review code. Tell them what changed, what to try, and what they
should see.

## Rules

- **Never put the owner's real name anywhere** in this repo: files, commits,
  PRs, releases. Use `Heff2010`, and placeholders like `YourUser`.
- **This repo is public.** Never commit server addresses, passwords, tokens or
  anything else private. Example addresses use `192.168.1.10`.
- Public text (README, release notes) carries the EXPERIMENTAL notice and
  says the server parts are currently private.
- Never push to `main`. Branch, PR, keep CI green. Merge only when the owner
  says so in the thread, and always squash-merge.
- Never use Plexamp's feature names. Ours are Mix, Drift and Keep playing.
- Licence: MPL-2.0, inherited from Finamp. Keep `LICENSE` and `NOTICE`, and
  keep the Finamp credit in the README and the About screen.
- iPhone builds must stay installable with Feather: unsigned `.ipa`, no
  entitlements that need Apple's approval (CarPlay, Siri, push).
