# Scratch ticket balance playtest

The NEXT baseline was build `41ad4dacb6ce`. The tuning applies to newly started runs. Existing saves keep their original market rules.

## Full runs

Standard $100 starts, ordinary travel fares, normal machine stock and the playable Rourke ending. The automated player operated the game controls. It advanced the cabinet clock in measured steps and skipped travel cinematics. Ending bankroll includes other play. Separate starts mint separate copies, even with the same seed. The transfer check compared the issued ID, edition, serial and finish across runs.

| Seed and decision | NEXT baseline | Tuned result |
| --- | --- | --- |
| TIDEGLASS-277 · scratch | $12 to reach the machine. A $5 Lucky 7s scratched for $0. Beat Rourke with $116. | The same ticket paid $0. Beat Rourke with $116. |
| ECON-4 · sell | $6 to reach the machine, $20 for Bonus Bingo, $16 from the station to the Punchline. The Collector paid $110. Finished with $145. | Vince paid $43 for Copper #066. The ticket cleared $7 after its price and the Punchline fare, or $1 after both fares. Finished with $78. |
| GOLD-ALDER-217 · save | Bought Lucky 7s Blue #025 for $5. After winning, packed that copy at home. A $7 trip in the next run led to a $24 Collector sale. | The foil Blue #025 survived checkout with its identity and finish intact. After a $7 fare the Gambler paid $19, leaving $112. Won both runs, ending with $117 and $145. |
| ECON-4 · scratch | See the sale above for the alternative on this seed. | The $20 Bonus Bingo paid $20 immediately. The player later lost the showdown, with $63 on the terminal report. |

In the delivery run on ECON-4, the player watched the cabinet for 171 seconds without queuing. When **VAN OUTSIDE** appeared, they joined at 1 Heat. Eight seconds later, at 9 Heat, the machine displayed **Restocked · +1 2-fer**. The player bought that $2 ticket and scratched it for $4. The run ended in victory with $109.

## Balance decisions

| Decision | What the player gets |
| --- | --- |
| Wait | An eight-second **VAN OUTSIDE** cue at the default clock speed signals an incoming delivery. Queuing still costs one Heat each second. Across 64 paired empty-cabinet trials, 35 deliveries lit the cue and 29 dry windows stayed dark. Full cabinets also stayed dark. Waiting protected first pick in all six trials where Vince otherwise took stock. |
| Scratch | Lucky 7s has a $20.20 average prize and a 51% blank chance. In 1,024 neutral-luck draws, 526 were blank and 288 beat Vince’s immediate bid. |
| Sell | Vince pays 80% of the current copy price. The Collector pays 215% for an exact match. With one sealed Lucky 7s, the old Collector matched 512 of 512 requests. The new Collector matched 214 in the same 64 seeds and eight sets. |
| Save | The Gambler pays 125% of the live copy price for one untouched print packed from home each run. The median offer was $15 versus Vince’s $10 for the same prints. The sale consumes the special bid and transfers the copy. |

The campaigns recorded nine terminal reports across the baseline and tuned builds. Local evidence is under `D:\CodexQA\BTH\runs` in `scratch-full-baseline-r04`, `scratch-tuned-full-r01` and `scratch-delivery-full-r01`.

[Repeatable balance check](../../scripts/tests/scratch_ticket_balance_check.gd) · [Collection and transfer audit](collectible-economy-audit.md)
