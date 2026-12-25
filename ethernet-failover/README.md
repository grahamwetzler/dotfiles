# ethernet-failover

Switches a Mac to Wi-Fi when its Ethernet adapter still has link but has stopped
passing traffic. macOS only fails over by itself when the link drops.

This is **opt-in per Mac**. Stow puts the script on every Mac, but nothing runs until:

```sh
ethernet-failover install
```

That generates the LaunchAgent and loads it. `ethernet-failover uninstall` undoes it,
and `ethernet-failover status` shows what it sees without changing anything.

## What it does

Every 20 seconds it pings the router over the first active Ethernet service that's
ahead of Wi-Fi.

- **Failover:** after 5 unanswered pings in a row, it moves Wi-Fi to the top of the
  service order, but only if Wi-Fi can reach its own router.
- **Recovery:** after at least 5 minutes, once 10 pings in a row succeed over Ethernet,
  it restores the original order. Unplugging the adapter restores it straight away.

It posts a notification each time it switches. The log is
`~/Library/Logs/ethernet-failover.log`.

## Gotchas

- **Wi-Fi has to stay on and connected**, and Ethernet has to be above it in the
  service order.
- **The router has to answer pings.** Until it has answered once over Ethernet, the
  script never fails over, so install it while Ethernet is working.
- **It needs an admin account** that can change network settings without a password.
  `install` checks this.
- **It doesn't revive the adapter.** That may take unplugging it and plugging it back in.
- **Open connections over Ethernet don't move.** Apps have to reconnect.
