import RiceMathLinalgSmall

let det = try LinalgSmall.determinant([3, 8, 4, 6], n: 2)
print(det)
do {
    _ = try LinalgSmall.solve([0], n: 1, b: [1])
} catch let error as LinalgError {
    print("\(error.kind) \(error.argument) \(error.reason)")
}
