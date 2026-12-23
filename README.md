# Prymer plugins

Prymer gives your team's AI a memory, and gives you the final say over what it remembers. With the plugin for Claude Code or Codex, your AI reads your team's notes before it acts, and it can search and write notes. Your chats are saved the way your team chose.

You need a Mac, a Prymer team, and Claude Code or Codex.

## Before you start

Most people can skip this. Check whether one of these is you:

- **You have the old Prymer plugin.** Turn it off. Both are called `prymer`, and only one can be on. For Claude Code, type `claude plugin disable prymer@prymer`. For Codex, open `~/.codex/config.toml` and set `enabled = false` under `[plugins."prymer@prymer"]`.
- **You added this plugin from a folder.** Type `claude plugin marketplace remove prymer-machine`, or Claude Code won't add it from here.
- **Your Mac offers to install developer tools when you type a command below.** Say yes, wait for it to finish, then type the command again. Claude Code and Codex get plugins with `git`, which comes with those tools.

## Claude Code

Type these in Terminal:

```bash
claude plugin marketplace add builtbyberry/prymer-plugins
claude plugin install prymer@prymer-machine
```

## Codex

Type these in Terminal:

```bash
codex plugin marketplace add builtbyberry/prymer-plugins
codex plugin add prymer@prymer-machine
```

**Codex asks you to trust the plugin's hooks.** Hooks are what let your AI read your notes and save your chats. Say yes. If you said no, type `/hooks` in Codex and trust the Prymer hooks. Codex can ask again when an update changes them.

## What happens next

Start a chat. The plugin does the rest:

1. It downloads Prymer, checks that it's ours and starts it. This takes a minute or so, and your chat goes on meanwhile.
2. Your chat shows a link to approve this Mac. Open it, check that it's your Mac, and choose Approve. The link works for 10 minutes. If it runs out, start a new chat for another.

Only use a link your own chat just showed you. If you approve a link someone sent you, their computer can read your notes.

## Update the plugin

Prymer itself keeps up to date: each new chat checks for a newer one. The plugin changes less often, and you update it yourself.

For Claude Code, type both of these, then start a new chat:

```bash
claude plugin marketplace update prymer-machine
claude plugin update prymer@prymer-machine
```

For Codex, type this, then start a new chat:

```bash
codex plugin marketplace upgrade prymer-machine
```

## Builds

This is also where builds of Prymer for Macs are published. Every build is signed by its maker, Daniel Berry (team 3A5B83E5D4), and checked by Apple. You'll find them under [Releases](https://github.com/builtbyberry/prymer-plugins/releases).

## License

The plugins are under the [Apache License 2.0](LICENSE).
