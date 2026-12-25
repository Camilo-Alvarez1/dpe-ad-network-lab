# Page Template

Every component page on this site follows the same layout, so a reader always knows where to find the design, the configuration and the proof. Copy the block below into a new page and replace the placeholders.

!!! note "Conventions"
    - File and image names: lowercase with hyphens (`dhcp.md`, `s7-dhcp-scope.png`). An image name starts with its session code.
    - Page titles: Title Case.
    - Present tense, plain and precise. No passwords, keys, serial numbers, MAC addresses or real client data.
    - Screenshots live in `docs/assets/img/` and enter the repo only through the [approval workflow](workflow.md).

```markdown
# <Title>
> **Session:** S7 · **Date:** Mon DD, YYYY · **Status:** Complete | In progress

## Summary
Two or three sentences: what this component does for the business.

## Design decisions
| Decision | Choice | Why |
| --- | --- | --- |
| | | |

Related ADR: [ADR-0XX](../01-design/adr/adr-0xx-title.md)

## Configuration
1. Step, with the exact command that was run:

    ```powershell
    Get-Command
    ```

    ![What the screenshot proves](../assets/img/s7-topic.png)

## Validation
| Test | Command | Expected | Actual |
| --- | --- | --- | --- |
| | | | |

## Troubleshooting / lessons learned
What went wrong and how it was fixed.

## References
- Microsoft Learn, OPNsense, TrueNAS, Veeam or vendor documentation.
```

## Section meanings

| Section | Answers |
| --- | --- |
| Summary | Why the business needs this component |
| Design decisions | What was chosen and why, linked to an ADR when one exists |
| Configuration | Exactly how it was built, reproducibly |
| Validation | Proof that it works: expected vs actual results |
| Troubleshooting / lessons learned | What broke and what was learned |
| References | Where the method came from |
