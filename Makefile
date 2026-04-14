.PHONY: sync-to sync-from status

sync-to:
	bash scripts/sync-to-opencode.sh

sync-from:
	bash scripts/sync-from-opencode.sh

status:
	git status --short
