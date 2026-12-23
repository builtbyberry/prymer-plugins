#!/bin/sh
# Runs Prymer for one of this plugin's hooks, if it's on this Mac. The hook's JSON goes to it on stdin.
#
# As a chat starts (--chat-starts), it also has set-up.sh put Prymer here, or bring it up to date, without the chat
# waiting for it. If there's no Prymer yet it says so, and the other hooks stay quiet, so the person hears it once.

prymer="$HOME/.local/bin/prymer"

if [ "$1" = "--chat-starts" ]; then
    shift
    nohup sh "$(dirname "$0")/set-up.sh" </dev/null >/dev/null 2>&1 &

    if [ ! -x "$prymer" ]; then
        if [ -e "$HOME/Library/Application Support/app.prymer.machine/set-up/failed" ]; then
            echo '{"systemMessage":"Prymer couldn'\''t finish setting itself up on this Mac, so it'\''s trying again. This chat goes on without your team'\''s notes. What went wrong is in ~/Library/Application Support/app.prymer.machine/logs/set-up.log."}'
        else
            echo '{"systemMessage":"Prymer is setting itself up on this Mac. This chat goes on without your team'\''s notes until it'\''s ready."}'
        fi
    fi
fi

if [ -x "$prymer" ]; then
    exec "$prymer" "$@"
fi

exit 0
