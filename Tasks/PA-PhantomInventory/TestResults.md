# PA / FCOItemSaver / AutoCategory test results

Tim's eight-case comparison, started 24 December 2026. Record results as
reported; earlier observations do not establish every combination below.

Use the same items and transfer sequence for each case. "Filter" means the
FCO filter hides the tested items on that screen; "Not" means it does not.
"Name" and "Cat" are AutoCategory's name and category modes.

| # | AC | Withdraw | Deposit | Phantom rows | Notes |
|---|---|---|---|---|---|
| 1 | Name | Not | Not | Probably no | Provisional, based on earlier observations; exact case not confirmed. |
| 2 | Name | Not | Filter | Probably no | Provisional, based on earlier observations; exact case not confirmed. |
| 3 | Name | Filter | Not | Probably no | Provisional, based on earlier observations; exact case not confirmed. |
| 4 | Name | Filter | Filter | Probably no | Provisional, based on earlier observations; exact case not confirmed. |
| 5 | Cat | Not | Not | Probably no | Provisional, based on earlier observations; exact case not confirmed. |
| 6 | Cat | Not | Filter | No | Tim confirmed: "7 6 both fine as well". |
| 7 | Cat | Filter | Not | No | Tim confirmed: "7 6 both fine as well". |
| 8 | Cat | Filter | Filter | Yes after clean setup | Tim confirmed phantom rows after setting up without IC and ReloadUI. Earlier run was clear; later runs failed with and without IC. |

## Test context

- PA was last verified as official, unpatched 2026.12.16.
- Tim is testing PA Banking, FCOItemSaver and AutoCategory with dependencies.
- The previously reported withdrawal involved 17 non-stackable items.
- Tim provisionally expects cases 1-5 to be clear based on earlier observations.
  Exact-case confirmation remains pending.
- Tim confirmed cases 6-8 have no phantom rows. The current test setup does not
  reproduce the earlier failure on those runs.
- Tim also reports having seen phantom rows with only these three addons and
  dependencies. The three-addon reproduction is intermittent, not ruled out.
- Without IC, resetting requires changing filters to find and manually return
  items. The reset sequence is a possible uncontrolled difference between runs;
  no causal link has been established.
- With IC added to return the items, Tim reports case 8 produces phantom rows.
- Tim then reproduced case 8 without IC enabled. IC is not required to be
  enabled for that failure; any effect of the previous reset remains unresolved.
  He will set up without IC, ReloadUI, and test again.
- Tim confirmed case 8 also fails after setup without IC followed by ReloadUI.
  The three-addon setup reproduces the failure without IC-assisted reset or
  leftover runtime state from IC. Earlier clear runs remain recorded.
- Tim stopped the test matrix because reproduction and manual resetting are
  too difficult to perform reliably. Record the observed association, not a
  guaranteed reproduction recipe. The three-addon
  interaction and tested workaround were reported to the PA author.
