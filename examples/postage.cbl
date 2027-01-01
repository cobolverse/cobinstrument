identification division.
program-id. postage.
data division.
working-storage section.
01 fee pic 99 usage comp-3 value 8.
procedure division.
price-pack.
    compute fee = fee + 4
    if fee > 10
        subtract 1 from fee
    end-if
    display "FEE " fee
    goback.
