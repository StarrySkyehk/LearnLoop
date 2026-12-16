import Foundation

enum StepByStepSolverEngine {
    // MARK: - 1. 一元一次方程: ax + b = cx + d

    static func solveLinear(a: Double, b: Double, c: Double, d: Double) -> SolverResult {
        let lhs = formatLinearExpression(xCoeff: a, constant: b)
        let rhs = formatLinearExpression(xCoeff: c, constant: d)
        let eqSummary = "\(lhs) = \(rhs)"

        var steps: [TutorialStep] = []

        // Step 1: Move x terms to left, constants to right
        let xCoeffNet = a - c
        let constNet = d - b

        let movedXPart: String
        if abs(c) < 1e-9 {
            movedXPart = formatTerm(a, variable: "x", isFirst: true)
        } else {
            let first = formatTerm(a, variable: "x", isFirst: true)
            let movedC = formatTerm(-c, variable: "x", isFirst: false)
            movedXPart = "\(first) \(movedC)"
        }

        let movedConstPart: String
        if abs(b) < 1e-9 {
            movedConstPart = formatNumber(d)
        } else {
            let firstD = formatNumber(d)
            let movedB = formatSignedConstant(-b)
            movedConstPart = "\(firstD) \(movedB)"
        }

        steps.append(TutorialStep(
            id: "lin-1",
            stepNumber: 1,
            actionTitle: "分家搬家：带 x 的放左边，纯数字放右边",
            beforeExpression: eqSummary,
            operationBadge: "移项要变号（+ 变 −，− 变 +）",
            afterExpression: "\(movedXPart) = \(movedConstPart)",
            plainExplanation: "把右边的 \(formatTerm(c, variable: "x", isFirst: true)) 搬到等号左边，同时把左边的常数 \(formatNumber(b)) 搬到等号右边。记住：只要跨过等号“桥”，正号变负号，负号变正号！",
            ultraBasicNote: "如果本来右边就没有 x（系数为 0），那左边就不用动；如果有 +cx 搬过去就变成 −cx，如果是 −cx 搬过去就变成 +cx。常数 b 也是完全一样的道理。",
            pitfallAlert: "最常见低级错误：把数字搬过等号时忘记变号！一定要默念“过桥变身”。"
        ))

        // Step 2: Combine like terms
        let combinedExpr = "\(formatTerm(xCoeffNet, variable: "x", isFirst: true)) = \(formatNumber(constNet))"
        steps.append(TutorialStep(
            id: "lin-2",
            stepNumber: 2,
            actionTitle: "合并同类项（左边算 x 的个数，右边算数字）",
            beforeExpression: "\(movedXPart) = \(movedConstPart)",
            operationBadge: "直接做加减法",
            afterExpression: combinedExpr,
            plainExplanation: "左边把 x 前面的系数相减：(\(formatNumber(a))) − (\(formatNumber(c))) = \(formatNumber(xCoeffNet))；右边把纯数字相减：(\(formatNumber(d))) − (\(formatNumber(b))) = \(formatNumber(constNet))。",
            ultraBasicNote: "可以把 x 想成“苹果”：\(formatNumber(a)) 个苹果减掉 \(formatNumber(c)) 个苹果，等于 \(formatNumber(xCoeffNet)) 个苹果。",
            pitfallAlert: nil
        ))

        if abs(xCoeffNet) < 1e-9 {
            let isIdentity = abs(constNet) < 1e-9
            let conclusion = isIdentity ? "0 = 0（恒等式，x 可以是任意实数）" : "0 = \(formatNumber(constNet))（矛盾，方程无解）"
            steps.append(TutorialStep(
                id: "lin-3",
                stepNumber: 3,
                actionTitle: "检查特殊情况",
                beforeExpression: combinedExpr,
                operationBadge: "x 的系数变成 0 了",
                afterExpression: conclusion,
                plainExplanation: isIdentity
                    ? "两边 x 刚好抵消完，剩下的数字也相等，说明不管 x 代什么数两边都相等。"
                    : "两边 x 抵消完了，但 0 不可能等于 \(formatNumber(constNet))，说明没有任何 x 能满足这条方程。",
                ultraBasicNote: "在 DSE 题里如果遇到这种情况，记得停下来检查一下自己有没有抄错正负号！",
                pitfallAlert: "千万不能用 0 去做除数！"
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: isIdentity ? "x 为任意实数" : "方程无解 (No solution)",
                dseTip: "遇到 0x 时不要慌，写清楚左右两边化简结果再下结论。",
                steps: steps
            )
        }

        // Step 3: Divide by xCoeffNet
        let resultVal = constNet / xCoeffNet
        let exactAns = formatExactAndDecimal(numerator: constNet, denominator: xCoeffNet)
        steps.append(TutorialStep(
            id: "lin-3",
            stepNumber: 3,
            actionTitle: "把 x 旁边的倍数“除过去”",
            beforeExpression: combinedExpr,
            operationBadge: "两边同时除以 \(formatNumber(xCoeffNet))",
            afterExpression: "x = \(exactAns)",
            plainExplanation: "x 前面乘着 \(formatNumber(xCoeffNet))，想让 x 单独留下来，就两边同时除以 \(formatNumber(xCoeffNet))：x = [[ \(formatNumber(constNet)) | \(formatNumber(xCoeffNet)) ]] = \(exactAns)。",
            ultraBasicNote: "记住：乘号和除号过桥不需要把正负号反过来！如果除以一个负数（例如 ÷(-2)），用“正负得负，负负得正”来判断结果的正负号。",
            pitfallAlert: "不要把除数写反！永远是【右边的数 ÷ x前面的数】，不是大数除以小数！"
        ))

        // Step 4: Check by substitution
        let lhsCheck = a * resultVal + b
        let rhsCheck = c * resultVal + d
        steps.append(TutorialStep(
            id: "lin-4",
            stepNumber: 4,
            actionTitle: "代入验算（考场稳拿全分秘诀）",
            beforeExpression: "把 x = \(formatNumber(resultVal)) 代回原方程",
            operationBadge: "左边 vs 右边",
            afterExpression: "左边 = \(formatNumber(lhsCheck))，右边 = \(formatNumber(rhsCheck))",
            plainExplanation: "把算出来的 x 代回一开始的式子，左边算出来是 \(formatNumber(lhsCheck))，右边算出来是 \(formatNumber(rhsCheck))，两边一模一样，100% 做对了！",
            ultraBasicNote: "在 DSE 考场，把答案按进计算器代回去检验只需 5 秒钟，能帮你救回无数粗心丢掉的分数。",
            pitfallAlert: nil
        ))

        return SolverResult(
            equationSummary: eqSummary,
            finalAnswer: "x = \(exactAns)",
            dseTip: "一元一次方程是主项变换和联立方程的地基，记住两句口诀：①加减移项要变号；②系数乘除不反号，永远右边除以左边。",
            steps: steps
        )
    }

    // MARK: - 2. 一元二次方程: ax² + bx + c = 0

    static func solveQuadratic(a: Double, b: Double, c: Double) -> SolverResult {
        if abs(a) < 1e-9 {
            return solveLinear(a: b, b: c, c: 0, d: 0)
        }

        let eqSummary = "\(formatQuadraticExpression(a: a, b: b, c: c)) = 0"
        var steps: [TutorialStep] = []

        // Step 1: Identify a, b, c
        steps.append(TutorialStep(
            id: "quad-1",
            stepNumber: 1,
            actionTitle: "认清三位主角：a、b、c（连同前面的正负号！）",
            beforeExpression: eqSummary,
            operationBadge: "对照标准式 ax² + bx + c = 0",
            afterExpression: "a = \(formatNumber(a))，b = \(formatNumber(b))，c = \(formatNumber(c))",
            plainExplanation: "x² 前面的数是 a，x 前面的数是 b，孤零零的数字是 c。千万记得把数字前面的负号一起带着走！",
            ultraBasicNote: "如果看到 x² 没写数字，那 a 就是 1；如果看到 −x²，那 a 就是 -1；如果缺少 x 那一项，那 b 就是 0。",
            pitfallAlert: "最常见错误：看到 −5x，却写成 b = 5（丢了负号）！"
        ))

        // Step 2: Discriminant Δ = b² - 4ac
        let bSquared = b * b
        let fourAC = 4 * a * c
        let delta = bSquared - fourAC

        steps.append(TutorialStep(
            id: "quad-2",
            stepNumber: 2,
            actionTitle: "先算判别式 Δ = b² − 4ac（看看有几个解）",
            beforeExpression: "Δ = (\(formatNumber(b)))² − 4(\(formatNumber(a)))(\(formatNumber(c)))",
            operationBadge: "先算平方和乘法，再做减法",
            afterExpression: "Δ = \(formatNumber(bSquared)) − (\(formatNumber(fourAC))) = \(formatNumber(delta))",
            plainExplanation: "判别式 Δ 就像温度计：Δ > 0 有两个不同实根；Δ = 0 只有一个重根；Δ < 0 说明没有实数根。",
            ultraBasicNote: "负数平方一定是正数！比如 (-5)² = (-5) × (-5) = +25。如果用计算器按，负号一定要加括号 (-5)²，否则计算器会算成 -25！",
            pitfallAlert: "算 b² 时一定要给负数加括号！"
        ))

        if delta < -1e-9 {
            steps.append(TutorialStep(
                id: "quad-3",
                stepNumber: 3,
                actionTitle: "判断结果：Δ < 0 无实根",
                beforeExpression: "Δ = \(formatNumber(delta)) < 0",
                operationBadge: "负数不能开平方根",
                afterExpression: "没有实根 (No real roots)",
                plainExplanation: "因为求根公式里有 √Δ，在实数范围里负数无法开根号，所以这条方程没有实根。",
                ultraBasicNote: "在 Casio 计算器上按 FMN01 或二次方程程序时，如果屏幕右上角出现小的 'i' 或 'R<->I'，就是没有实根的意思。",
                pitfallAlert: nil
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: "没有实根 (No real roots)",
                dseTip: "DSE 题目如果问 why there are no real roots，只需写出 Δ = \(formatNumber(delta)) < 0 就能拿全分！",
                steps: steps
            )
        }

        let twoA = 2 * a
        let minusB = -b

        if abs(delta) < 1e-9 {
            let root = minusB / twoA
            let exactRoot = formatExactAndDecimal(numerator: minusB, denominator: twoA)
            steps.append(TutorialStep(
                id: "quad-3",
                stepNumber: 3,
                actionTitle: "代入求根公式 x = (-b ± √Δ) / (2a)",
                beforeExpression: "x = [[ \(formatNumber(minusB)) ± √0 | 2 × (\(formatNumber(a))) ]]",
                operationBadge: "√0 = 0，只剩一个重根",
                afterExpression: "x = [[ \(formatNumber(minusB)) | \(formatNumber(twoA)) ]] = \(exactRoot)",
                plainExplanation: "因为 Δ = 0，加 0 和减 0 结果一样，所以方程只有一个二重实根。",
                ultraBasicNote: "注意公式开头是 -b，意思就是把 b 的正负号反过来：如果 b = -6，那 -b 就是 +6。",
                pitfallAlert: nil
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: "x = \(exactRoot)（重根）",
                dseTip: "在 Paper 1 记得先写代入求根公式的步骤分 (M1)，哪怕用计算器直接按出答案也要补回公式代入过程！",
                steps: steps
            )
        }

        let sqrtDelta = sqrt(delta)
        let r1 = (minusB + sqrtDelta) / twoA
        let r2 = (minusB - sqrtDelta) / twoA

        steps.append(TutorialStep(
            id: "quad-3",
            stepNumber: 3,
            actionTitle: "代入求根公式，拆成“加号路”和“减号路”",
            beforeExpression: "x = [[ \(formatNumber(minusB)) ± √\(formatNumber(delta)) | \(formatNumber(twoA)) ]]",
            operationBadge: "√\(formatNumber(delta)) ≈ \(formatNumber(sqrtDelta))",
            afterExpression: "x₁ = [[ \(formatNumber(minusB)) + \(formatNumber(sqrtDelta)) | \(formatNumber(twoA)) ]] 或 x₂ = [[ \(formatNumber(minusB)) − \(formatNumber(sqrtDelta)) | \(formatNumber(twoA)) ]]",
            plainExplanation: "符号 ± 的意思是“一个取加号、一个取减号”，所以会算出两个答案。记住先算完分子的加减，最后才除以分母 \(formatNumber(twoA))！",
            ultraBasicNote: "用计算器算分子时记得先按 = 再除以 \(formatNumber(twoA))，或者给分子整体加括号：( \(formatNumber(minusB)) + √\(formatNumber(delta)) ) ÷ \(formatNumber(twoA))。",
            pitfallAlert: "千万不要只用加减号后面的数除以 2a，整个分子都要除以 2a！"
        ))

        let ansString = "x = \(formatNumber(r1)) 或 x = \(formatNumber(r2))"
        steps.append(TutorialStep(
            id: "quad-4",
            stepNumber: 4,
            actionTitle: "写出最终答案（检查是否需要保留 3 位有效数字）",
            beforeExpression: "x₁ = \(formatNumber(r1))，x₂ = \(formatNumber(r2))",
            operationBadge: "核对完毕",
            afterExpression: ansString,
            plainExplanation: "两个根分别是 \(formatNumber(r1)) 和 \(formatNumber(r2))。如果题目算出来是无限小数，DSE 默认要求准确到 3 位有效数字 (3 sig. fig.)。",
            ultraBasicNote: "在 Casio fx-50FH II 可以输入内置 Quadratic 程式验证答案，但考卷上写步骤仍要写出公式代入那一行才给步骤分。",
            pitfallAlert: nil
        ))

        return SolverResult(
            equationSummary: eqSummary,
            finalAnswer: ansString,
            dseTip: "遇到数字很大或不好十字相乘的二次方程，直接套求根公式 x = (-b ± √(b²-4ac)) / (2a) 最稳！",
            steps: steps
        )
    }

    // MARK: - 3. 联立二元一次方程

    static func solveSimultaneous(
        a1: Double, b1: Double, c1: Double,
        a2: Double, b2: Double, c2: Double
    ) -> SolverResult {
        let eq1 = "\(formatLinearPair(xCoeff: a1, yCoeff: b1)) = \(formatNumber(c1))"
        let eq2 = "\(formatLinearPair(xCoeff: a2, yCoeff: b2)) = \(formatNumber(c2))"
        let eqSummary = "(1) \(eq1)\n(2) \(eq2)"

        let det = a1 * b2 - a2 * b1
        var steps: [TutorialStep] = []

        if abs(det) < 1e-9 {
            steps.append(TutorialStep(
                id: "sim-1",
                stepNumber: 1,
                actionTitle: "检查两条方程是否平行或重合",
                beforeExpression: eqSummary,
                operationBadge: "a₁b₂ − a₂b₁ = 0",
                afterExpression: "没有唯一解",
                plainExplanation: "两条方程的 x 与 y 比例完全一样，消掉 x 的同时 y 也会一起消失，所以没有唯一的 (x, y) 交点。",
                ultraBasicNote: "就像两条平行的马路永远不会相交（或者两条完全重叠），因此算不出唯一的交点坐标。",
                pitfallAlert: nil
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: "无唯一解",
                dseTip: "DSE 必考题通常一定有唯一整数或简单分数解，遇到这种情况检查是否输错正负号。",
                steps: steps
            )
        }

        // Eliminate y: multiply (1) by b2 and (2) by b1, then subtract
        // Wait: if b1 is 0 or b2 is 0, handle directly!
        if abs(b1) < 1e-9 {
            let xVal = c1 / a1
            let yVal = (c2 - a2 * xVal) / b2
            let xText = formatExactAndDecimal(numerator: c1, denominator: a1)
            let yText = formatExactAndDecimal(numerator: c2 - a2 * xVal, denominator: b2)
            steps.append(TutorialStep(
                id: "sim-1",
                stepNumber: 1,
                actionTitle: "方程 (1) 没有 y，直接先求 x",
                beforeExpression: eq1,
                operationBadge: "两边除以 \(formatNumber(a1))",
                afterExpression: "x = \(xText)",
                plainExplanation: "方程 (1) 只有 x，直接解出 x = \(xText)。",
                ultraBasicNote: "少了 y 反而更简单，当成普通一元一次方程解就行了。",
                pitfallAlert: nil
            ))
            steps.append(TutorialStep(
                id: "sim-2",
                stepNumber: 2,
                actionTitle: "把 x 代入方程 (2) 求 y",
                beforeExpression: eq2,
                operationBadge: "代入 x = \(formatNumber(xVal))",
                afterExpression: "y = \(yText)",
                plainExplanation: "把求出的 x 放回方程 (2)，算出 y = \(yText)。",
                ultraBasicNote: "算完记得把 x 和 y 分别代入原式心算验证一下。",
                pitfallAlert: nil
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: "x = \(xText), y = \(yText)",
                dseTip: "联立方程在 Paper 1 往往有 4 分：写出消元过程 (M1) + 算出第一个未知数 (A1) + 代入求第二个 (M1) + 两个答案全对 (A1)。",
                steps: steps
            )
        }

        if abs(b2) < 1e-9 {
            let xVal = c2 / a2
            let yVal = (c1 - a1 * xVal) / b1
            let xText = formatExactAndDecimal(numerator: c2, denominator: a2)
            let yText = formatExactAndDecimal(numerator: c1 - a1 * xVal, denominator: b1)
            steps.append(TutorialStep(
                id: "sim-1",
                stepNumber: 1,
                actionTitle: "方程 (2) 没有 y，直接先求 x",
                beforeExpression: eq2,
                operationBadge: "两边除以 \(formatNumber(a2))",
                afterExpression: "x = \(xText)",
                plainExplanation: "方程 (2) 只有 x，直接解出 x = \(xText)。",
                ultraBasicNote: "遇到只有一个字母的式子，优先解它！",
                pitfallAlert: nil
            ))
            steps.append(TutorialStep(
                id: "sim-2",
                stepNumber: 2,
                actionTitle: "把 x 代入方程 (1) 求 y",
                beforeExpression: eq1,
                operationBadge: "代入 x = \(formatNumber(xVal))",
                afterExpression: "y = \(yText)",
                plainExplanation: "把 x 放回方程 (1) 解出 y = \(yText)。",
                ultraBasicNote: "留意正负号即可。",
                pitfallAlert: nil
            ))
            return SolverResult(
                equationSummary: eqSummary,
                finalAnswer: "x = \(xText), y = \(yText)",
                dseTip: "考场一定要用计算器内建 Simultaneous 模式核对答案！",
                steps: steps
            )
        }

        // Standard elimination of y
        let mult1 = abs(b2)
        let mult2 = abs(b1)
        let useAddition = (b1 * b2) < 0

        let na1 = a1 * mult1
        let nb1 = b1 * mult1
        let nc1 = c1 * mult1

        let na2 = a2 * mult2
        let nb2 = b2 * mult2
        let nc2 = c2 * mult2

        let scaled1 = "\(formatLinearPair(xCoeff: na1, yCoeff: nb1)) = \(formatNumber(nc1))"
        let scaled2 = "\(formatLinearPair(xCoeff: na2, yCoeff: nb2)) = \(formatNumber(nc2))"

        steps.append(TutorialStep(
            id: "sim-1",
            stepNumber: 1,
            actionTitle: "用“消元法”：先把两条式子的 y 变得一样大",
            beforeExpression: "(1) \(eq1)\n(2) \(eq2)",
            operationBadge: "(1) 整条乘以 \(formatNumber(mult1))；(2) 整条乘以 \(formatNumber(mult2))",
            afterExpression: "(3) \(scaled1)\n(4) \(scaled2)",
            plainExplanation: "为了消掉 y，我们让两条方程里的 y 系数变成相同的数字 \(formatNumber(abs(nb1)))。记住等号左边和右边每一项都要一起乘！",
            ultraBasicNote: "为什么右边也要乘？因为天平两边同时放大相同倍数，天平才会继续保持平衡。漏乘常数项是零基础同学最常踩的坑！",
            pitfallAlert: "等号右边的常数一定要跟着乘！不能只乘左边！"
        ))

        let combinedX = useAddition ? (na1 + na2) : (na1 - na2)
        let combinedC = useAddition ? (nc1 + nc2) : (nc1 - nc2)
        let opWord = useAddition ? "(3) + (4)" : "(3) − (4)"
        let opReason = useAddition
            ? "因为两条式子的 y 一正一负，相加就会刚好抵消变成 0！"
            : "因为两条式子的 y 同号（都是正或都是负），相减就会刚好抵消变成 0！"

        steps.append(TutorialStep(
            id: "sim-2",
            stepNumber: 2,
            actionTitle: "把 (3) 和 (4) 合并，彻底消灭 y",
            beforeExpression: "(3) \(scaled1)\n(4) \(scaled2)",
            operationBadge: opWord,
            afterExpression: "\(formatTerm(combinedX, variable: "x", isFirst: true)) = \(formatNumber(combinedC))",
            plainExplanation: "\(opReason) 相消之后只剩下 x：(\(formatNumber(na1))) \(useAddition ? "+" : "−") (\(formatNumber(na2))) x = \(formatNumber(nc1)) \(useAddition ? "+" : "−") (\(formatNumber(nc2)))。",
            ultraBasicNote: "如果做减法时遇到减一个负数（例如 5 - (-3)），记住“负负得正”，等于 5 + 3 = 8！",
            pitfallAlert: "做整条式子相减时，最容易在常数和负号处出错，建议把每项都加括号再减。"
        ))

        let xVal = combinedC / combinedX
        let xText = formatExactAndDecimal(numerator: combinedC, denominator: combinedX)
        steps.append(TutorialStep(
            id: "sim-3",
            stepNumber: 3,
            actionTitle: "解出第一个未知数 x",
            beforeExpression: "\(formatTerm(combinedX, variable: "x", isFirst: true)) = \(formatNumber(combinedC))",
            operationBadge: "两边除以 \(formatNumber(combinedX))",
            afterExpression: "x = \(xText)",
            plainExplanation: "两边同时除以 \(formatNumber(combinedX))，算出 x = \(xText)。",
            ultraBasicNote: "DSE 里大部分联立方程的答案都会是整数或很简单的分数；如果你算出奇怪小数，先回头检查 Step 2 有没有减错正负号。",
            pitfallAlert: nil
        ))

        let rhsAfterSub = c1 - a1 * xVal
        let yVal = rhsAfterSub / b1
        let yText = formatExactAndDecimal(numerator: rhsAfterSub, denominator: b1)
        steps.append(TutorialStep(
            id: "sim-4",
            stepNumber: 4,
            actionTitle: "把 x 代回方程 (1)，解出 y",
            beforeExpression: eq1,
            operationBadge: "把 x 换成 \(formatNumber(xVal))",
            afterExpression: "\(formatNumber(a1 * xVal)) \(formatTerm(b1, variable: "y", isFirst: false)) = \(formatNumber(c1))  →  y = \(yText)",
            plainExplanation: "把 \(formatNumber(a1)) × (\(formatNumber(xVal))) = \(formatNumber(a1 * xVal)) 算出来，移项到右边变成 \(formatNumber(c1)) − (\(formatNumber(a1 * xVal))) = \(formatNumber(rhsAfterSub))，再除以 \(formatNumber(b1)) 得到 y = \(yText)。",
            ultraBasicNote: "最后可以代入方程 (2) 验算：\(formatNumber(a2))×(\(formatNumber(xVal))) + \(formatNumber(b2))×(\(formatNumber(yVal))) = \(formatNumber(a2 * xVal + b2 * yVal))，与 \(formatNumber(c2)) 一致！",
            pitfallAlert: nil
        ))

        return SolverResult(
            equationSummary: eqSummary,
            finalAnswer: "x = \(xText),  y = \(yText)",
            dseTip: "Casio 计算器（MODE → EQN → Unknowns 2）可以直接按出 x 和 y，用来核对自己的手写步骤百发百中！",
            steps: steps
        )
    }

    // MARK: - 4. 百分数：盈亏与折扣

    static func solvePercentage(scenario: PercentageScenario, value1: Double, value2: Double) -> SolverResult {
        var steps: [TutorialStep] = []

        switch scenario {
        case .markedToSelling:
            let marked = value1
            let discountPct = value2
            let factor = 1.0 - discountPct / 100.0
            let selling = marked * factor
            let summary = "标价 = $\(formatNumber(marked))，折扣 = \(formatNumber(discountPct))%"

            steps.append(TutorialStep(
                id: "pct-1",
                stepNumber: 1,
                actionTitle: "先算“打完折还剩几成”",
                beforeExpression: "原价算 100%，减去折扣 \(formatNumber(discountPct))%",
                operationBadge: "1 − \(formatNumber(discountPct))%",
                afterExpression: "付钱比例 = \(formatNumber(100 - discountPct))% = \(formatNumber(factor))",
                plainExplanation: "减价 \(formatNumber(discountPct))% 的意思，就是客人只需要付原本标价的 \(formatNumber(100 - discountPct))%。",
                ultraBasicNote: "举个例子：打 8 折（20% off）= 减价 20% = 只需付 80% = 0.8 倍。",
                pitfallAlert: "小心区分中文“八折”和英文“20% off / 20% discount”：两者是一回事，都是减掉 20%，付 80%！"
            ))
            steps.append(TutorialStep(
                id: "pct-2",
                stepNumber: 2,
                actionTitle: "套公式：售价 = 标价 × (1 − 折扣%)",
                beforeExpression: "售价 = \(formatNumber(marked)) × (1 − \(formatNumber(discountPct))%)",
                operationBadge: "直接相乘",
                afterExpression: "售价 = \(formatNumber(marked)) × \(formatNumber(factor)) = $\(formatNumber(selling))",
                plainExplanation: "把标价 $\(formatNumber(marked)) 乘以 \(formatNumber(factor))，直接得出折后售价 $\(formatNumber(selling))。",
                ultraBasicNote: "顺着推（已知大原价求折后价）用【乘法】；反着推（已知折后价求原标价）才用【除法】。",
                pitfallAlert: nil
            ))

            return SolverResult(
                equationSummary: summary,
                finalAnswer: "售价 = $\(formatNumber(selling))",
                dseTip: "顺向求售价直接用乘法：Marked Price × (1 - Discount%)。",
                steps: steps
            )

        case .sellingToMarked:
            let selling = value1
            let discountPct = value2
            let factor = 1.0 - discountPct / 100.0
            let summary = "售价 = $\(formatNumber(selling))，折扣 = \(formatNumber(discountPct))%"

            if abs(factor) < 1e-9 || discountPct >= 100 {
                steps.append(TutorialStep(
                    id: "pct-1",
                    stepNumber: 1,
                    actionTitle: "检查折扣数字",
                    beforeExpression: "折扣 = \(formatNumber(discountPct))%",
                    operationBadge: "比例为 0 或负数",
                    afterExpression: "无法反推标价",
                    plainExplanation: "折扣达到或超过 100% 时（等于免费送），无法通过售价反推原标价。",
                    ultraBasicNote: "正常商品折扣在 1% 到 99% 之间。",
                    pitfallAlert: nil
                ))
                return SolverResult(equationSummary: summary, finalAnswer: "输入折扣无效", dseTip: "请检查折扣百分率是否小于 100。", steps: steps)
            }

            let marked = selling / factor
            steps.append(TutorialStep(
                id: "pct-1",
                stepNumber: 1,
                actionTitle: "千万别直接加回 \(formatNumber(discountPct))%！先设标价为 x",
                beforeExpression: "设标价 = x",
                operationBadge: "列出等价关系",
                afterExpression: "x × (1 − \(formatNumber(discountPct))%) = \(formatNumber(selling))",
                plainExplanation: "折后售价是由【标价】乘以 (1 − \(formatNumber(discountPct))%) 得来的，所以把未知的标价写成 x，等号右边放已知售价 $\(formatNumber(selling))。",
                ultraBasicNote: "为什么不能拿 $\(formatNumber(selling)) 直接乘 (1 + \(formatNumber(discountPct))%)？因为基数变了！折扣永远是用【原来的标价】来乘，不是用打折后的售价来乘。",
                pitfallAlert: "DSE 第一大陷阱！已知折后价反推原标价，绝对不是乘 (1 + r%)，一定要用【除以 (1 - r%)】！"
            ))
            steps.append(TutorialStep(
                id: "pct-2",
                stepNumber: 2,
                actionTitle: "把系数除过去，反推出标价",
                beforeExpression: "\(formatNumber(factor))x = \(formatNumber(selling))",
                operationBadge: "两边除以 \(formatNumber(factor))",
                afterExpression: "x = [[ \(formatNumber(selling)) | \(formatNumber(factor)) ]] = $\(formatNumber(marked))",
                plainExplanation: "把 \(formatNumber(selling)) 除以 \(formatNumber(factor))，算出原来的标价是 $\(formatNumber(marked))。",
                ultraBasicNote: "算出来后检验一下：标价应该比折后售价贵！如果算出来反而更便宜，说明你乘除方向弄反了。",
                pitfallAlert: nil
            ))

            return SolverResult(
                equationSummary: summary,
                finalAnswer: "标价 = $\(formatNumber(marked))",
                dseTip: "这题每年 Paper 1/2 必考！记住口诀：【求原价/标价/成本 → 找除法】，而且验算看原标价是否大于折后价。",
                steps: steps
            )

        case .costToSelling:
            let cost = value1
            let pct = value2
            let factor = 1.0 + pct / 100.0
            let selling = cost * factor
            let label = pct >= 0 ? "盈利 (Profit) \(formatNumber(pct))%" : "亏损 (Loss) \(formatNumber(abs(pct)))%"
            let summary = "成本 = $\(formatNumber(cost))，\(label)"

            steps.append(TutorialStep(
                id: "pct-1",
                stepNumber: 1,
                actionTitle: "确定倍率：(1 + 盈利%) 或 (1 − 亏损%)",
                beforeExpression: "成本当作 100%，\(label)",
                operationBadge: pct >= 0 ? "1 + \(formatNumber(pct))%" : "1 − \(formatNumber(abs(pct)))%",
                afterExpression: "售价倍率 = \(formatNumber(factor))",
                plainExplanation: pct >= 0
                    ? "赚了 \(formatNumber(pct))%，等于老板收回 100% 成本再加上 \(formatNumber(pct))% 利润，一共是成本的 \(formatNumber(factor)) 倍。"
                    : "亏了 \(formatNumber(abs(pct)))%，等于在 100% 成本里少收了 \(formatNumber(abs(pct)))%，只收回成本的 \(formatNumber(factor)) 倍。",
                ultraBasicNote: "盈亏永远以【成本 Cost】做基准（底数）。",
                pitfallAlert: nil
            ))
            steps.append(TutorialStep(
                id: "pct-2",
                stepNumber: 2,
                actionTitle: "计算售价：成本 × 倍率",
                beforeExpression: "售价 = \(formatNumber(cost)) × \(formatNumber(factor))",
                operationBadge: "直接相乘",
                afterExpression: "售价 = $\(formatNumber(selling))",
                plainExplanation: "把成本 $\(formatNumber(cost)) 乘以 \(formatNumber(factor))，得到售价 $\(formatNumber(selling))。",
                ultraBasicNote: "赚了售价就比成本大；亏了售价就比成本小。",
                pitfallAlert: nil
            ))

            return SolverResult(
                equationSummary: summary,
                finalAnswer: "售价 = $\(formatNumber(selling))",
                dseTip: "盈利 = 乘 (1 + r%)，亏损 = 乘 (1 - r%)。",
                steps: steps
            )

        case .costAndSellingToProfit:
            let cost = value1
            let selling = value2
            let summary = "成本 = $\(formatNumber(cost))，售价 = $\(formatNumber(selling))"

            if abs(cost) < 1e-9 {
                steps.append(TutorialStep(
                    id: "pct-1",
                    stepNumber: 1,
                    actionTitle: "检查成本",
                    beforeExpression: "成本 = 0",
                    operationBadge: "分母不能为 0",
                    afterExpression: "无法计算百分率",
                    plainExplanation: "成本为 0 时无法作为分母计算盈亏百分率。",
                    ultraBasicNote: "请输入大于 0 的成本金额。",
                    pitfallAlert: nil
                ))
                return SolverResult(equationSummary: summary, finalAnswer: "成本必须大于 0", dseTip: "分母永远是成本。", steps: steps)
            }

            let diff = selling - cost
            let pct = (diff / cost) * 100.0
            let isProfit = diff >= 0

            steps.append(TutorialStep(
                id: "pct-1",
                stepNumber: 1,
                actionTitle: "先算赚了还是赔了多少钱（差额）",
                beforeExpression: "售价 − 成本 = \(formatNumber(selling)) − \(formatNumber(cost))",
                operationBadge: isProfit ? "售价 > 成本 → 盈利" : "售价 < 成本 → 亏损",
                afterExpression: "\(isProfit ? "盈利" : "亏损") = $\(formatNumber(abs(diff)))",
                plainExplanation: isProfit
                    ? "卖出的价钱 $\(formatNumber(selling)) 比本钱 $\(formatNumber(cost)) 多，所以赚了 $\(formatNumber(diff))。"
                    : "卖出的价钱 $\(formatNumber(selling)) 比本钱 $\(formatNumber(cost)) 少，所以赔了 $\(formatNumber(abs(diff)))。",
                ultraBasicNote: "永远拿“大数减掉小数”就能看出差了多少钱，再对比售价和成本谁大，判断是赚还是赔。",
                pitfallAlert: nil
            ))
            steps.append(TutorialStep(
                id: "pct-2",
                stepNumber: 2,
                actionTitle: "记住铁律：盈亏百分率的分母永远是【成本】！",
                beforeExpression: "\(isProfit ? "盈利" : "亏损")% = [[ 差额 | 成本 ]] × 100%",
                operationBadge: "代入数字",
                afterExpression: "[[ \(formatNumber(abs(diff))) | \(formatNumber(cost)) ]] × 100% = \(formatNumber(abs(pct)))%",
                plainExplanation: "把赚/赔的金额 $\(formatNumber(abs(diff))) 除以成本 $\(formatNumber(cost))，再乘以 100%，得出\(isProfit ? "盈利" : "亏损")百分率 = \(formatNumber(abs(pct)))%。",
                ultraBasicNote: "为什么分母不是售价？因为做生意看的是“本钱翻了多少”，本钱永远蹲在分母下面！",
                pitfallAlert: "绝不能把售价放进分母！考卷看到 Profit % / Loss %，分母无条件填 Cost（成本）。"
            ))

            let finalAns = isProfit ? "盈利 \(formatNumber(abs(pct)))%" : "亏损 \(formatNumber(abs(pct)))%"
            return SolverResult(
                equationSummary: summary,
                finalAnswer: finalAns,
                dseTip: "看到“求盈利/亏损百分率”，立刻默念：差额 ÷ 成本 × 100%！",
                steps: steps
            )
        }
    }

    // MARK: - Formatting Helpers

    static func formatNumber(_ value: Double) -> String {
        let cleaned = abs(value) < 1e-9 ? 0.0 : value
        if abs(cleaned - cleaned.rounded()) < 1e-7 {
            return String(Int(cleaned.rounded()))
        }
        let formatted = String(format: "%.3f", cleaned)
        var trimmed = formatted
        while trimmed.contains(".") && (trimmed.hasSuffix("0") || trimmed.hasSuffix(".")) {
            if trimmed.hasSuffix(".") {
                trimmed.removeLast()
                break
            }
            trimmed.removeLast()
        }
        return trimmed
    }

    static func formatExactAndDecimal(numerator: Double, denominator: Double) -> String {
        if abs(denominator) < 1e-9 { return "无定义" }
        let ratio = numerator / denominator
        if abs(ratio) < 1e-9 { return "0" }
        if abs(ratio - ratio.rounded()) < 1e-7 {
            return String(Int(ratio.rounded()))
        }
        // Check if both are close to integers for exact fraction formatting
        if abs(numerator - numerator.rounded()) < 1e-7 && abs(denominator - denominator.rounded()) < 1e-7 {
            var n = Int(numerator.rounded())
            var d = Int(denominator.rounded())
            if d < 0 {
                n = -n
                d = -d
            }
            let divisor = gcd(abs(n), abs(d))
            n /= divisor
            d /= divisor
            if d == 1 { return "\(n)" }
            let sign = n < 0 ? "-" : ""
            return "\(sign)[[\(abs(n))|\(d)]] (≈ \(formatNumber(ratio)))"
        }
        return formatNumber(ratio)
    }

    private static func gcd(_ a: Int, _ b: Int) -> Int {
        var x = a
        var y = b
        while y != 0 {
            let r = x % y
            x = y
            y = r
        }
        return max(x, 1)
    }

    private static func formatTerm(_ coeff: Double, variable: String, isFirst: Bool) -> String {
        let absVal = abs(coeff)
        let mag: String
        if abs(absVal - 1.0) < 1e-7 {
            mag = variable
        } else {
            mag = "\(formatNumber(absVal))\(variable)"
        }
        if isFirst {
            return coeff < 0 ? "-\(mag)" : mag
        } else {
            return coeff < 0 ? "− \(mag)" : "+ \(mag)"
        }
    }

    private static func formatSignedConstant(_ value: Double) -> String {
        let absText = formatNumber(abs(value))
        return value < 0 ? "− \(absText)" : "+ \(absText)"
    }

    private static func formatLinearExpression(xCoeff: Double, constant: Double) -> String {
        if abs(xCoeff) < 1e-9 {
            return formatNumber(constant)
        }
        let xPart = formatTerm(xCoeff, variable: "x", isFirst: true)
        if abs(constant) < 1e-9 {
            return xPart
        }
        return "\(xPart) \(formatSignedConstant(constant))"
    }

    private static func formatQuadraticExpression(a: Double, b: Double, c: Double) -> String {
        var parts: [String] = []
        parts.append(formatTerm(a, variable: "x²", isFirst: true))
        if abs(b) >= 1e-9 {
            parts.append(formatTerm(b, variable: "x", isFirst: false))
        }
        if abs(c) >= 1e-9 {
            parts.append(formatSignedConstant(c))
        }
        return parts.joined(separator: " ")
    }

    private static func formatLinearPair(xCoeff: Double, yCoeff: Double) -> String {
        if abs(xCoeff) < 1e-9 {
            return formatTerm(yCoeff, variable: "y", isFirst: true)
        }
        if abs(yCoeff) < 1e-9 {
            return formatTerm(xCoeff, variable: "x", isFirst: true)
        }
        return "\(formatTerm(xCoeff, variable: "x", isFirst: true)) \(formatTerm(yCoeff, variable: "y", isFirst: false))"
    }
}
