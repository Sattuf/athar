Integration test to add (task DB-04): build a dev pack with `python3 tools/build_pack.py content/events/hijra/hijra.json /tmp/packs --include-drafts`,
open it with `SqliteContentRepository.openPack`, and assert the same searches as tools/tests/test_pack.py return the same ids.
Both implementations must agree — that is the contract.
