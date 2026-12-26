import Foundation
for (input, expected) in [("500×4", "2000"), ("0.1+0.2", "0.3"), ("2+3×4", "14"), ("(2+3)×4", "20"), ("200−10%", "180"), ("−4÷2", "−2")] {
    var parser = Parser(input)
    let actual = try parser.result()
    precondition(actual == expected, input + " -> " + actual)
}
var calc = Calculator()
for key in ["1", "÷", "0", "="] { calc.press(key) }
precondition(!calc.error.isEmpty)

