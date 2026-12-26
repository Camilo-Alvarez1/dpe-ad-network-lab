# ADR-003: Active Directory Domain Name

> **Status:** Accepted · **Date:** Dec 19, 2026 · **Session:** D3 · **Owner:** Camilo Alvarez

## Context

Desert Peak Engineering needs one place to manage every sign-in (R-01) and to remove a departing employee's access in one action (R-02). That means a new Active Directory forest, and the forest root domain name is the one AD decision that cannot be changed cheaply later: renaming a domain means rebuilding or a risky rename procedure across every DC, member and application.

Facts and constraints:

- The firm owns the public domain `desertpeakeng.com` (registered in P0, WHOIS privacy on). Its email will run on Microsoft 365 under that name.
- Public DNS for `desertpeakeng.com` is hosted at Cloudflare. Internal DNS runs on DPE-DC01.
- Staff should sign in with the same name as their email address.
- The domain is built first on the interim host and moved to DPE-HV01 in MG1 ([ADR-004](adr-004-interim-host.md)); the name is not affected by that move.

## Options considered

| Option | Pros | Cons |
| --- | --- | --- |
| `dpe.local` (non-routable suffix) | Common in older small-business installs; no clash with public DNS | `.local` is reserved for multicast DNS (RFC 6762) and breaks mDNS/Bonjour devices; public CAs will not issue certificates for it; needs a UPN suffix workaround for Microsoft 365 sign-in |
| `desertpeakeng.com` (same as public) | Short; matches email | Split-brain DNS: every public record (website, mail, Microsoft 365 autodiscover) must be copied into internal DNS by hand, and the internal zone shadows the public one |
| `corp.desertpeakeng.lan` or another made-up suffix | No clash | Same certificate and future-proofing problems as `.local`; the suffix could become a real public TLD |
| **`ad.desertpeakeng.com` (subdomain of the owned domain)** | Microsoft's recommended pattern; globally unique because the firm owns the parent; no split-brain; public DNS and internal DNS each stay authoritative for their own zone; certificates possible | Slightly longer FQDN; needs a UPN suffix so users sign in as `name@desertpeakeng.com` |

## Decision

Desert Peak Engineering uses **`ad.desertpeakeng.com`** as its forest root domain, with these related settings:

| Setting | Value | Why |
| --- | --- | --- |
| Forest root domain (FQDN) | `ad.desertpeakeng.com` | Subdomain of a domain the firm owns |
| NetBIOS name | `DPE` | Short, matches the company code, under the 15-character limit |
| Forest and domain functional level | Windows Server 2025 | Every DC runs Windows Server 2025; no older DCs to support |
| Additional UPN suffix | `desertpeakeng.com` | Users sign in as `first.last@desertpeakeng.com`, the same as their email |
| Internal DNS | AD-integrated zone `ad.desertpeakeng.com` on DPE-DC01, forwarders to the internet resolvers | DC owns internal names; Cloudflare keeps owning public names |
| Public DNS | No `ad` records published at Cloudflare | Internal names never leak to the internet |

## Consequences

- **Positive:** no split-brain DNS to maintain; sign-in name matches email for Microsoft 365 later; the name is unique worldwide, so it never collides with another network or a future VPN partner.
- **Negative / trade-offs:** the FQDN is longer to type; the UPN suffix must be added before users are created (the D3 scripts do this first); `ad` must never be delegated or used at Cloudflare.
- **Done:** DPE-DC01 was promoted with this name in S5 ([DC01 Build](../../03-identity/dc1-build.md)).
- **Follow-up:** DNS reverse zone and forwarders (S6); UPN suffix, OUs, groups and users from the D3 scripts (S8).

## Production note

A real client deployment would use the same pattern. It would also add a second domain controller so the domain survives the loss of one DC (stretch goal DPE-DC02), and would sync identities to Microsoft Entra ID with Entra Connect, which is why the UPN suffix matches the email domain.

## References

- [Selecting the forest root domain (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/plan/selecting-the-forest-root-domain)
- [Naming conventions in Active Directory for computers, domains, sites and OUs (Microsoft Learn)](https://learn.microsoft.com/en-us/troubleshoot/windows-server/active-directory/naming-conventions-for-computer-domain-site-ou)
- [Active Directory Domain Services functional levels (Microsoft Learn)](https://learn.microsoft.com/en-us/windows-server/identity/ad-ds/active-directory-functional-levels)
- [RFC 6762: Multicast DNS (.local)](https://www.rfc-editor.org/rfc/rfc6762)
