# LocalFlow

LocalFlow is a local macOS dictation app inspired by Wispr Flow. It records audio when you hold a global hotkey, sends the finished recording to OpenAI transcription, then pastes the cleaned text into the currently active app.

## V1 features

- Native macOS menu bar app.
- Floating recording card with a display-synced, noise-gated 14-segment live PCM envelope fed by a low-latency hardware render monitor.
- Shared interactive liquid orb for the dashboard and recording card, with multicolor motion, pointer attraction, and reduced-motion support.
- Product-style LocalFlow Hub with home, history, word insights, dictionary, settings and diagnostics.
- Hold-to-talk hotkey: `Fn` first, with `Option+Space` fallback.
- Toggle hotkey: `Fn+Space`.
- `Escape` cancels the active recording without transcribing or pasting it.
- Local temporary audio recording, deleted after transcription.
- OpenAI transcription with `gpt-transcribe` and French defaults. Dictionary terms and common tech names (Claude, Opus, Sonnet, SaaS, Vercel…) are sent as `keywords`, so English words inside French sentences keep their spelling. `.env` files that still name `gpt-4o-mini-transcribe` or `gpt-4o-transcribe`, which OpenAI retires on 2027-02-26, are upgraded on load. Recordings under 0.6 s are discarded, because models invent text on them.
- Prompt Mode turns spoken notes into the clear, actionable prompt a receiving AI would genuinely want: natural prose for simple requests and only as much structure and technical precision as the content actually needs.
- Mail Mode turns a dictation into a complete ready-to-paste email while preserving the user's voice and technical vocabulary. It detects explicit intent such as corporate, formal, relaxed, chill, warm, or direct; without a cue it defaults to a natural human tone rather than corporate language.
- App-aware prompt hints for Terminal/Codex, Cursor, WhatsApp and Telegram.
- Local editable dictionary and replacement rules.
- Automatic paste into native and custom editors, including Electron-based apps, through a protected temporary clipboard.
- Local text-only history with retention pruning; word counts for statistics outlive expired transcripts.
- Bounded retries for temporary network, rate-limit and OpenAI service errors.
- Automatic update checks with an in-app “Mise à jour” action that preserves local settings, dictionary, and history.

## Install from source

Prerequisites:

- macOS 13 or later.
- Xcode or Xcode Command Line Tools.
- An OpenAI API key.

### Quick install

Install or update LocalFlow with one Terminal command:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/azz1804/localflow/main/install.sh)"
```

The installer downloads the latest source, builds LocalFlow, installs it in `/Applications`, and launches it. On a first install, it can securely prompt for the OpenAI API key with hidden input. Existing settings and history are preserved during updates.

If an earlier installation contains an empty or placeholder API key, rerunning the same command now offers to repair the key while preserving modes, hotkeys, themes, and history.

To replace a key that exists but is rejected by OpenAI, run:

```bash
LOCALFLOW_RESET_API_KEY=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/azz1804/localflow/main/install.sh)"
```

If Xcode Command Line Tools are missing, macOS opens their installer. Once it finishes, run the command again.

### Manual install

Clone the repository, then create a local `.env` file:

```bash
git clone https://github.com/azz1804/localflow.git LocalFlow
cd LocalFlow
cp .env.example .env
```

Edit `.env` and set your own key:

```text
OPENAI_API_KEY=sk-your-key
```

Optionally copy the example dictionary and add your own terms:

```bash
cp Config/dictionary.example.json Config/dictionary.json
```

Install LocalFlow into `/Applications`:

```bash
./Scripts/install_app.sh
```

The install script builds the app, copies it to `/Applications/LocalFlow.app`, removes any stale `~/Applications/LocalFlow.app`, then launches the installed app.

On first install, if the repository contains `.env` and the runtime config does not exist yet, the script copies:

```text
~/LocalFlow/.env
```

to:

```text
~/Library/Application Support/LocalFlow/.env
```

The `.env` file is not copied into `/Applications/LocalFlow.app`.

Alternative: you can install first, then open `LF > Open LocalFlow > Settings`, paste your OpenAI key there, and click `Save Settings`. This creates or updates:

```text
~/Library/Application Support/LocalFlow/.env
```

For a user-local install instead of a global install:

```bash
./Scripts/install_app.sh ~/Applications
```

## Permissions

The first launch will require Microphone permission. Automatic paste requires Accessibility permission. `Fn` and other global key listeners require Input Monitoring permission.

If macOS does not show the Accessibility prompt, open:

```text
System Settings > Privacy & Security > Accessibility
```

Then enable LocalFlow. If it appears twice after rebuilds, remove the old entry and add the latest app bundle again.

Also open:

```text
System Settings > Privacy & Security > Input Monitoring
```

Enable LocalFlow there too if `Fn` does nothing while the app is running. `Option+Space` is registered through the Carbon hotkey API as a reliable fallback, but `Fn` still needs Input Monitoring.

## Usage

- Hold `Fn` to record, then release to transcribe and paste.
- If `Fn` conflicts with macOS, hold `Option+Space`.
- Press `Fn+Space` to start/stop toggle recording.
- Optionally enable `Double-clap control` in Settings, then clap twice to start or finish a hands-free dictation. LocalFlow listens through the built-in Mac microphone while idle to avoid degrading AirPods playback.
- Press `Escape` to discard the active recording without transcribing or pasting it.
- When AirPods or another Bluetooth headset is selected as the microphone, LocalFlow uses the built-in Mac microphone by default to preserve high-quality Bluetooth playback. Disable `Protect AirPods audio` in Settings if you explicitly want the headset microphone.
- Hotkey engine restarts are safely deferred while recording, so `Escape` and Fn release remain reliable.
- While holding `Fn`, press `Space` to lock the current hold recording into toggle mode.
- Use the menu bar icon for manual start/stop, Prompt Mode, Mail Mode, opening LocalFlow and quitting.
- When a new version is published, open LocalFlow from the menu-bar orb and press `Mise à jour` in the persistent update banner. LocalFlow installs the exact detected version and relaunches automatically.
- Switch directly between Raw mode, Prompt, and Mail from the Home dashboard or from the three-way control in the recording bar. The choice is saved automatically.
- Double-click the recording bar to collapse it into an orb, double-click the orb to expand it, or drag either form anywhere on screen. The expanded bar automatically becomes vertical when placed near the left or right edge.
- Enable `Prompt Mode` to remove speech artifacts and clarify the goal, context, constraints, and expected output without answering or inventing details. Detailed dictations retain their full context, first-person voice, emotional intensity, and stated rationale.
- Enable `Mail Mode` to add a subject, greeting, readable paragraphs and closing without inventing a recipient or missing context.
- Choose `Open History` from the menu bar icon for instant access to recent transcripts.
- Edit settings from `LF > Open LocalFlow > Settings`, or edit `~/Library/Application Support/LocalFlow/.env`, then use `Diagnostics > Reload Config and Dictionary` or restart the app.
- Edit `~/Library/Application Support/LocalFlow/dictionary.json`, then use `Diagnostics > Reload Config and Dictionary`.
- `Config/dictionary.json` is the project-side fallback copied into the app bundle during build.

## Settings

Menu bar items:

- `Start Recording` / `Stop Recording`: manual recording control.
- `Prompt Mode`: rewrites the transcript as an AI-ready prompt for the current session.
- `Mail Mode`: formats the transcript as a ready-to-paste email for the current session.
- `Open LocalFlow`: opens the graphical interface.
- `Open History`: opens the graphical interface directly on local transcripts.
- `Quit LocalFlow`: quits the background app.

## Graphical interface

Open it from `LF > Open LocalFlow`.

- `Home`: see LocalFlow status, shortcut guidance, key metrics, weekly activity and recent transcripts.
- `History`: search and browse transcripts grouped by day, inspect raw/final text, copy an item or clear local history.
- `Words & Stats`: track lifetime words, dictation speed, voice time, estimated time saved, streaks, typical dictation length, this week versus the previous one, top applications and the share of each output mode.
- `Dictionary`: edit vocabulary terms and replacement rules. Terms are one per line. Replacements use `spoken phrase = final text`.
- `Settings`: choose Raw, Prompt, or Mail output; edit the OpenAI key, models, language, hotkeys, double-clap control, clipboard restore and history retention.
- `Diagnostics`: inspect hotkey status, permissions, file paths and logs, or restart the hotkey engine.

Settings are saved to:

```text
~/Library/Application Support/LocalFlow/.env
```

Dictionary edits are saved to:

```text
~/Library/Application Support/LocalFlow/dictionary.json
```

## Local data

At runtime, LocalFlow stores editable/runtime data in:

```text
~/Library/Application Support/LocalFlow/
```

Files:

- `.env` for local config and `OPENAI_API_KEY`.
- `dictionary.json` for terms and replacement rules.
- `history.jsonl` for text-only dictation history.
- `localflow.log` for diagnostics.
- `update.log` for the latest in-app installation attempt.

Audio files are temporary and removed after processing.

Do not edit files inside `/Applications/LocalFlow.app` directly. That app bundle is replaced on every install. Editable user data belongs in `~/Library/Application Support/LocalFlow/`.

## Testing

```bash
swift test
./Scripts/build_app.sh
./Scripts/doctor.sh
```

Manual smoke test:

1. Open TextEdit first. Put the cursor in a blank document.
2. Hold `Fn`, say: `Bonjour Codex, peux-tu m'aider à écrire un message WhatsApp ?`, then release.
3. If `Fn` does nothing, use `Option+Space`.
4. Confirm the floating bar shows `Recording`, then `Processing`, then `Pasted`.
5. Confirm the text appears at the cursor.
6. Open Terminal or Cursor and repeat with a technical prompt.
7. Open `LF > Open LocalFlow > History` and confirm the text-only record appears.
8. Click the row-level `Copy` button and confirm the full generated text is copied.
9. Open `Dictionary`, add `code ex = Codex` to replacements, save, dictate `code ex`, and confirm the pasted output uses `Codex`.

## Verification performed during development

- `swift test`: 196 unit tests passing (2 optional paid API evaluations skipped by default).
- `./Scripts/build_app.sh`: release `.app` bundle created.
- `plutil -lint`: generated `Info.plist` is valid.
- `codesign --verify --deep --strict`: ad-hoc signed bundle verifies.

Live transcription requires a valid `OPENAI_API_KEY` in `~/Library/Application Support/LocalFlow/.env`.

## Troubleshooting

- No text is pasted after transcription: check Accessibility permission.
- Recording fails immediately: check Microphone permission.
- `Fn` does nothing: enable LocalFlow in `System Settings > Privacy & Security > Input Monitoring`, then open `LF > Open LocalFlow > Diagnostics` and click `Retry Hotkeys`, or restart LocalFlow.
- After pressing `Fn`, open `LF > Open LocalFlow > Diagnostics` and check `Last hotkey`. `Fn via HID` means LocalFlow caught it through the low-level listener; if it still says `none`, macOS did not deliver the key event to LocalFlow.
- `Option+Space` does nothing: open `LF > Open LocalFlow > Diagnostics` and check the hotkey status or diagnostic log.
- OpenAI error appears in the floating bar: check `OPENAI_API_KEY`, model names and network access.
- If LocalFlow only shows the error symbol, open the menu-bar orb and choose `Open LocalFlow`. Authentication and model-access failures now open `Settings` automatically with the exact corrective message.
- Clipboard content changes briefly: this is expected; LocalFlow restores it after paste by default.
- If macOS shows LocalFlow as enabled but LocalFlow still reports missing permission, remove the old LocalFlow entry from that permission pane, run `./Scripts/install_app.sh`, and add `/Applications/LocalFlow.app` again.
- Diagnostics are written to `~/Library/Application Support/LocalFlow/localflow.log`.

## Attribution

LocalFlow began as a derivative of [gregoiregllt/localflow](https://github.com/gregoiregllt/localflow) and has since been substantially redesigned and extended. It remains available under the Apache License 2.0; see [LICENSE](LICENSE).
