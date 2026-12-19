# paperless

A LaunchAgent that uploads anything dropped in `~/Inbox` to
[Paperless-ngx](https://docs.paperless-ngx.com), then moves it to the Trash.

| File                                                   | What it is                          |
| ------------------------------------------------------ | ----------------------------------- |
| `.local/bin/paperless-inbox.py`                        | The uploader, a [uv script](https://docs.astral.sh/uv/guides/scripts/) |
| `Library/LaunchAgents/net.wetzler.paperless-inbox.plist` | Runs it whenever `~/Inbox` is non-empty |

## Setup on a new Mac

Stow links both files, and the Brewfile installs `uv`, but the job also needs its
settings and loading:

1. In Pangolin, create a shareable link for the Paperless resource and copy the token
   ID and token from its **Access Token Usage** section, which is only shown once. If
   the link expires, uploads stop until it's replaced.

2. Run `op-keychain-sync` to copy the Paperless API token from 1Password to the
   keychain, as `paperless-api-key`. Run it again whenever the token changes.

   Store the Paperless URL and the Pangolin token by hand (each prompts for its value;
   add `-U` to replace an existing one):

   ```sh
   security add-generic-password -s paperless-inbox -a url -w
   security add-generic-password -s paperless-inbox -a pangolin-token-id -w
   security add-generic-password -s paperless-inbox -a pangolin-token -w
   ```

3. Create the inbox and load the job:

   ```sh
   mkdir -p ~/Inbox
   launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/net.wetzler.paperless-inbox.plist
   ```

After changing the plist, reload it with `launchctl bootout gui/$(id -u)/net.wetzler.paperless-inbox`
and then the `bootstrap` command again. Script changes take effect on the next run.

## What happens to a file

launchd (via `QueueDirectories`) keeps relaunching the script until `~/Inbox` is
empty, so every file has to leave:

- **Trash:** Paperless's task API confirmed it was consumed.
- **`~/Inbox Failed`:** Paperless rejected it (unsupported, a duplicate, consume
  error or timeout), or it was hidden. Hidden files are never uploaded;
  `.DS_Store` is just deleted.
- **Left in place, retried:** it was modified in the last 10 seconds, another app
  still has it open for writing, it looks like a partial download, or Paperless
  was unreachable. Retries are at most every 30 seconds.

A dropped folder is handled once nothing in it has changed for 10 seconds. Every
file inside it, including in subfolders, is handled as above, except that hidden
files are ignored. Rejected files keep their folder path under `~/Inbox Failed`.
Once no files are left, the folder goes to the Trash.

Once Paperless has acknowledged an upload, the file leaves the inbox even if
confirming it fails, so it isn't uploaded again. If the upload fails without an
acknowledgement (a timeout, say), the file stays and is retried. Whether Paperless
received the first attempt is unknown: if it didn't, the retry goes through
normally; if it did, the retry is rejected as a duplicate and the file lands in
`~/Inbox Failed`, with the existing document's ID in the log.

The log is `~/Library/Logs/paperless-inbox.log`.

## Gotchas

- **The inbox can't be in `~/Documents`, `~/Desktop` or `~/Downloads`.** launchd's
  folder watcher can't see into privacy-protected (TCC) folders, so the job never
  fires there, even with Full Disk Access granted to `uv`.
- **Paperless must reject duplicates.** Since v3 it accepts them unless
  `PAPERLESS_CONSUMER_DELETE_DUPLICATES=true` is set on the server.
- **Two tokens are checked on every request:** Pangolin's, then Paperless's. The log
  says which one was rejected.

The keychain settings can be overridden with `PAPERLESS_URL`, `PAPERLESS_TOKEN`,
`PANGOLIN_TOKEN_ID` and `PANGOLIN_TOKEN`, and the folders with `PAPERLESS_INBOX` and
`PAPERLESS_FAILED_DIR`. If you change the inbox, also change `QueueDirectories` in the
plist, since that's the folder launchd actually watches.
