# Triage labels

The five canonical roles from the skills, mapped to this repository's labels.

| Role | Label here | Meaning |
| --- | --- | --- |
| needs-triage | `needs-triage` | Maintainer must evaluate the issue |
| needs-info | `needs-info` | Waiting on the reporter |
| ready-for-agent | `ready-for-agent` | Fully specified, safe for an agent |
| ready-for-human | `ready-for-human` | Needs human judgement or access |
| wontfix | `wontfix` | Will not be actioned |

`scripts/init-repo.sh` creates these labels. New repositories created from
the template run it once; it is idempotent.

When a skill names a role, use the label in the middle column.
