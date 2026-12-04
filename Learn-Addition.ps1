# Learn-Addition.ps1
# A 3-knob model that learns addition from examples. Nobody tells it to "add".

# Training data: 200 random examples of a + b
$data = 1..200 | ForEach-Object {
    $a = Get-Random -Minimum 0 -Maximum 10
    $b = Get-Random -Minimum 0 -Maximum 10
    [pscustomobject]@{ A = $a; B = $b; Answer = $a + $b }
}

# The "brain": 3 knobs, starting random. It knows nothing.
$w1   = Get-Random -Minimum -1.0 -Maximum 1.0
$w2   = Get-Random -Minimum -1.0 -Maximum 1.0
$bias = 0.0
$learningRate = 0.001   # how big each nudge is

foreach ($epoch in 1..50) {             # one epoch = one pass through all examples
    $totalLoss = 0
    foreach ($row in $data) {
        $guess = $w1 * $row.A + $w2 * $row.B + $bias
        $miss  = $guess - $row.Answer
        $totalLoss += $miss * $miss

        # Nudge each knob in the direction that shrinks the miss
        $w1   -= $learningRate * $miss * $row.A
        $w2   -= $learningRate * $miss * $row.B
        $bias -= $learningRate * $miss
    }
    if ($epoch -in 1, 5, 10, 25, 50) {
        "Epoch {0,2}: avg error {1,8:N4} | w1={2:N3} w2={3:N3} bias={4:N3}" -f $epoch, ($totalLoss / $data.Count), $w1, $w2, $bias
    }
}

"`n2 + 2   = {0:N2}" -f ($w1 * 2 + $w2 * 2 + $bias)
"37 + 48 = {0:N2}  (never saw numbers this big)" -f ($w1 * 37 + $w2 * 48 + $bias)