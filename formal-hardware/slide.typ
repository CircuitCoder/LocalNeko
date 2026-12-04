#import "@preview/polylux:0.4.0": *
#import "@preview/shadowed:0.2.0": shadowed
#import "@preview/rubby:0.10.2": get-ruby
#import "@preview/shadowed:0.2.0": shadowed
#import "@preview/cetz:0.5.2"

#set page(paper: "presentation-16-9")
#let ruby = get-ruby()

#set text(
  font: ("Noto Serif", "Source Han Serif CN"),
  size: 18pt,
)

#let semi(content) = text(rgb("999999"), content)

#let xyslide = slide

#xyslide[
  #align(center + horizon)[
    #text(size: 2em, weight: "bold")[架构及硬件的形式化验证]

    一点理论和一点实践

    #image("./float.png", width: 120pt)
  ]
]

#xyslide[
  == Outline!

  #align(horizon)[
    - *关于形式化方法和工具的一些理论*，这样大家会了解一些他们的限制
    - *硬件验证的一些方法*，大概是怎样的框架，应该使用什么工具
    - *关注到处理器和架构验证的一些讨论*，现在常见的方法论，有的问题，我们的尝试
  ]

  #show: later

  #v(2em)
  最终会有提问时间，但是可以随时打断我！ #semi[灰色的内容是可以随便看看不用完全看懂的。]
]

#xyslide[
  == $x + y = y + x$?

  a.k.a. 什么是一个证明？

  #show: later

  枚举 + 计算:
  #semi[
  - 0 + 0 = 0 + 0
  - 1 + 0 = 0 + 1
  - 0 + 1 = 1 + 0
  - 2 + 0 = 0 + 2
  - ...
  ]

  #show: later

  #v(1em)
  归纳：

  #semi[
  $x = 0 => 0 + y = y = y + 0$

  $x = x' + 1 => x + y &= x' + 1 + y = x' + y + 1 \ &= y + x' + 1 = y + x$
  ]
]

#xyslide[
  == "形式化"
  #v(1em)

  “形式”或“正式”(formal) 与”具体“(concrete)、“案例”(case) 和“非正式” (informal) 对应，来自于 20 世纪初的数学公理化过程，词源上是指使用*可被机械化检查*的过程，对于*“代码“和”行为描述“本身*进行分析，而不是对于一个特定的执行/Trace进行分析。

  分析方法常常利用某种形式的数学/逻辑证明。

  #v(1em)

  #show: later

  ```cpp
  uint64_t foobar(uint64_t input) {
    return input * 2;
  }
  // post: forall x, (foobar(x) & 1) == 0
  ```

  #v(1em)

  #show: later
  ```sv
  assign c1 = (a & b) + (a ^ b);
  assign c2 = a | b;
  assert(c1 == c2);
  ```
]

#xyslide[
  == 常见的形式化方法

  #v(1em)

  - *模型检查* (model checker): 可满足性模理论 (SMT, e.g. z3)，有界模型检查 (BMC)

    #only(1)[#text(0.7em)[- 最简单好用，90% 的时间能够提供 90% 的正确性证明，但是因为运行时间限制无法做到完全完备。很依赖写法。]]

  #show: later
  - *等价性自动证明* (equivalence check): 逻辑等价性检查 (LEC, SLEC)

    #only(2)[#text(0.7em)[- 完备，安全，但是只能证明真的周期级对齐的行为（“Specification 过于具体”）。SLEC 的复杂度有问题。]]

  #show: later
  - *自动演绎验证框架* (pre/post condition deduction): 分离逻辑 (Separation logic) 自动证明框架

    #only(3)[#text(0.7em)[- 需要人手动标记不变量，具体内部的证明通常采用模型检查算法所以有相同的限制。]]

  #show: later
  - *交互定理证明器* (interactive theorem provers): *Lean*, Rocq, Agda, Isabelle/HOL...

    #only(4)[#text(0.7em)[- 表达能力最强，但是很手动]]

  #show: later

  #v(1em)

  并不是完全没有交叉的，例如演绎验证框架的自动证明过程中，会用 SMT 自动检查一些属性，分离逻辑可以作为一个框架被交互定理证明系统实现（所以很多证明不用手写）。
]

#xyslide[
  #set align(center + horizon)
  #semi[
  #grid(columns: (auto, auto), column-gutter: 2em)[
    ```lean
    example (x y : Int) :
        27 ≤ 11 * x + 13 * y →
        11 * x + 13 * y ≤ 45 →
        -10 ≤ 7 * x - 9 * y →
        7 * x - 9 * y ≤ 4 →
        False := by
      grind
    ```
  ][
    #show: later
    ```lean
    import Std.Tactic.BVDecide
    example : ∀ (a b : BitVec 64),
        (a &&& b) + (a ^^^ b) = a ||| b := by
      intros
      bv_decide
    ```
  ]
  ]
]

#xyslide[
  == 交互定理证明系统 (ITP)

  #v(2em)

  ITP 的内核其实和普通常见语言的类型检查系统类似的#footnote[#semi[See: Curry-Howard Correspondence. 和一阶逻辑/高阶逻辑的对应来自于高阶类型检查 (higher-order types) 和依值类型 (dependent types)。]]。函数签名 = 命题（函数样子），函数实现 = 证明（真的存在一个函数是这个样子）

  #only(1)[
  ```cpp
  std::string foobar(char);
  foobar("abc"); // Error!
  foobar('c') == "abc"; // Pass
  fooba('c') + 1; // Error!
  ```
  ]

  #show: later

  $(A -> B) and (B -> C) -> (A -> C)$
  #semi[
  #only(2)[
  ```cpp
  template<typename A, typename B, typename C>
  std::function<C(A)> syllogism(std::function<B(A)> hp1, std::function<C(B)> hp2) {
    return [=](A a) -> C {
      B b = hp1(a);
      return hp2(b);
    };
  }
  ```
  ]

  #only(3)[
    ```lean
    def syllogism {A B C : Prop} (hp1 : A -> B) (hp2 : B -> C) : A -> C :=
      fun a => hp2 (hp1 a)
    ```
  ]

  #only(4)[
    ```lean
    theorem syllogism {A B C : Prop} (hp1 : A -> B) (hp2 : B -> C) : A -> C := by
      intros a
      apply hp2
      apply hp1
      assumption
    ```
  ]
  ]
]

#xyslide[
  #set align(horizon + center)

  = 硬件与形式化方法
]

#xyslide[
  == Specification vs. Implementation

  硬件上通常我们希望证明一个电路“行为是符合某个 Specification 的”。这个电路可能不是纯组合电路。因此描述需要考虑时序信息。

  #show: later

  *LTL*: Linear temporal logic，允许我们描述带有时序的属性，撰写和检查证明。#text(0.7em)[其实就是 SVA。]

  #show: later

  - 周期精确的 Specification: "三周期后发生..."： *确定周期数的乘法器*
  - 周期不精确的 Specification: "迟早会发生...，在此之前 ...": *不确定周期数的除法器*

  #v(1em)
  #show: later
  $square$: 永远，$diamond$: 迟早，$circle$：下一周期。

  #only(4)[
    *$tack.r forall a, b. (square ("in_a" = a and "in_b" = b -> circle circle circle "out" = a times b))$*
  ]
  #only(5)[
    - *$tack.r square ("fire" -> diamond "out_valid")$*#h(2em) 如果除法器接受输入，那么迟早返回输出 (liveness)
    - *$tack.r square ("out_valid" -> "out" = "latched_a" / "latched_b")$*#h(2em) 输出是正确的 (correctness)
    #semi[
    - *$tack.r square (circle "busy" <-> ("fire" or "busy" and not "out_valid"))$*#h(2em) `busy` 表示除法器是否空闲
    - *$tack.r square ("busy" <-> not "in_ready")$*#h(2em) 如果除法器空闲，那么接受输入
    - *$tack.r square (not "busy" -> not "out_valid")$*#h(2em) 如果除法器空闲，那么不会输出。
    ]
  ]
]

#xyslide[
  == 抽象和证明组合性

  #v(2em)

  非常推荐使用*周期不精确*的描述方式：可以将一些实现细节抽象掉，并且使得证明的组合性更好。#footnote[#semi[See: equivalence vs. refinement]]

  #show: later

  #only(2)[
  ```sv
  module axi_buffer (...);
    fifo ar_q (...);
    fifo aw_q (...);
    fifo r_q (...);
    fifo w_q (...);
    fifo b_q (...);
  endmodule;
  ```

  “axi_buffer 行为正确 $arrow.l.double$ fifo 行为正确 $times$ 5"
  ]

  #only(3)[
  ```sv
  module exec (...);
    fu_mul mul (...);
    fu_div div (...);
  endmodule;
  ```

  “执行流水 exec 行为正确 $arrow.l.double$ fu_mul 行为正确 + fu_div 行为正确"
  - 怎么写 exec 的 Spec？
  - 如果 FU 种类增加/减少/变化了呢？如果指令路由变化了呢？
  ]

  #only(4)[
    抽象同时解决两个问题：
    - 内部实现调整不会影响外面用这个模块的正确性证明。
    - 允许 *可配参数电路* 的证明：$forall n_"核心数量" = 1, 2, ..., "电路"(n_"核心数量") tack.rr "Spec"$
  ]

  #only(5)[
    拆分模块极为重要，可以降低证明复杂度非常多，并且_为LLM指出证明通路_.
  ]
]

#xyslide[
  == 具体电路：编码和转换

  #v(2em)

  电路是用 SystemVerilog 写的。怎么用到形式化工具呢？

  #show: later

  - 选择 1: 使用 EDA 工具内的形式化验证框架: 常见的工具内含 SMT, BMC, LEC。
  #show: later
  #only("2-3")[- 选择 2: LLM 或者手动翻译到 Lean 里，使用 Lean 证明]
  #only("4-")[- #strike[选择 2: LLM 或者手动翻译到 Lean 里，使用 Lean 证明] *有编码问题！一致性怎么确认呢？*]
  #show: later
  #show: later
  - 选择 3: 写一个“翻译器”，将 SV 翻译到 Lean 里面
  - 选择 4: #strike[直接在 Lean 里面造 HDL 然后重写（笑）]

  #show: later

  翻译器本身的正确性是可证明的，Specification 可以选择在 Lean 里写，也可以选择用 SVA 写。
]

#xyslide[
  == ITP 的极限

  #v(2em)

  使用 Lean 证明电路行为是:
  - *完备的*： 所有可描述的行为都可以证明。
  - *安全的*: 不会证出来错的东西。
  - *高效的*： 检查证明非常快速
  #show: later
  - 但是 *不可判定*: 生成证明本身是困难的，没有通用的算法可以完成，存在确定性算法的问题子集内通常方法也具有高复杂度。

  #show: later

  LLM 可以帮助的主要是这个部分：可以视作一种高效的证明搜索器，并且可以帮助修改不好证明的 Spec。

  *推荐模块级的 Spec 本身至少人能看过。* 共享一些命题的定义可以简化看 Slop 的痛苦程度。证明可以通通不看。
]

#xyslide[
  == 形式化方法适用的内容

  #v(2em)

  *需要 100% 满足的行为*：用形式化方法证明很好！对应正确性 (correctness) 和进度保证 (liveness / forward progress)。

  #align(center)[
    “计算结果正确”，“异常立刻打断当前线程执行”，“路由无死锁”，“保证五周期内回应”
  ]

  #v(2em)

  不好做的：需要算数的，有概率的。

  #align(center)[
    ”随机访问下平均带宽达到 95%“，“顺序访问下 Cache miss rate 小于 2%”，
  ]
]

#xyslide[
  == 总体框架

  #v(2em)

  *如果使用 Lean*:

  - 使用一个翻译器将 SystemVerilog 中的电路实现翻译到 Lean 中。这个可以 Vibe coded.
  - 在 Lean 或者 SVA 中写出模块需要满足的对外表现的性质，推荐这部分由 LLM 辅助但是人能看懂。
  - 让 LLM Vibe 证明。推荐让 LLM 多尝试先用 Lean 内部的证明搜索工具，如果失败了再尝试撰写证明。

  适合的工作：端到端的验证（需要极强的证明组合性/证明复用），复杂 Specification（大块模块）。
]

#xyslide[
  == 如果不使用 Lean

  #v(2em)

  SMT 是一个非常好用的东西，并且*可能给你确凿的“正确性”证明*。

  - 组合 functional unit 的正确性证明
  - 冲突规避 (1-hot mux 正确性，已分配的寄存器不会被覆盖)

  SMT 工具目前和 LTL 的组合比较困难，所以时序信息通常被综合器在时间维度展开成 BMC。

  - Bounded liveness 证明： $k$ 周期内状态转移一定发生

  注意到 BMC 通常没有很好的组合性：每一层模块的 Bound 需要加起来。因此系统级或者大型模块的行为通常需要单独构造 Spec 以及表示为不是 LTL 的理论（#semi[例如自动机可达性理论，序理论等]），自动转换通常是不工作的。#text(0.7em)[又可以回到 Lean 或者 SMT 里了]。
]

#xyslide[
  #set align(horizon + center)

  = 处理器验证
]

#xyslide[
  == 处理器 Specification

  #v(1em)

  处理器的 ISA 形式化有两个用处：
  1. 可以用于硬件端到端证明的 Specificiation
  2. 可以用作软件行为证明的 model

  #v(1em)

  #show: later

  问题：*这两者的需求通常是冲突的*，以及 *处理器行为是非确定性的*.

  - 对于软件验证，取决于是软件想做形式化验证还是想做仿真，需要的 Spec 编码方式是不同的：是描述成一个抽象一对多关系 (执行前状态 -> 合法指令 -> 执行后状态)，还是描述成一个具体模型（具体写出一个模拟函数，但是需要考虑随机性）。
  - 从硬件验证来看，更希望写成 Soundness + Liveness 形式，可能会和上述的两个方式都不同。

  #show: later
  可以有多个 ISA Spec 模型，其等价性是可以证明的，各取所需。
]

#xyslide[
  == 处理器 Specification

  #v(2em)

  常见的构造方式：

  - 除了内存以外的内容，使用一个类似单周期处理器的描述方法。常见偷懒方法：忽略非法指令序列。 *Sail* 工具链可以将一个处理器模型翻译成 C++ 或者 Lean 实现。
  #show: later
  - 内存子系统：所有非确定性行为都被刷到了这里：内存模型。通常 ISA 有专门的形式化内存模型，这个模型通常表示为一个*序理论* （访存操作怎么排队，排完队之后一个访存结果怎么算出来）。序理论可以嵌入 z3，或者 Lean，或者任何其他工具。
]

#xyslide[
  == 非确定性和端到端验证

  #v(2em)

  - 错误程序：错误设置的 Scoreboard，访问不存在的物理地址（ISA 未定义的行为）
  - *内存延迟和 Cache 内容的随机性*。

  #show: later

  首先，可以跳过任何 UB：

  $
    tack.r forall P_"程序", "无 UB"(P_"程序") -> "实现"(P_"程序") in "ISA 行为"(P_"程序")
  $

  访存部分：#only("2")[#text(0.7em)[其实没人知道好办法是什么]。] #only("3-")[#strike[#text(0.7em)[其实没人知道好办法是什么]。]]

  #show: later

  #semi[
  目前正在进行的尝试：
  - 无访存片段的正确性验证 $->$ 访存发射和完成的真实时刻。
  - 带有访存片段的完整端到端验证：明确指令”存活“的条件。
  ]
]

#xyslide[
  == 其他工具的使用

  #v(2em)

  Sail 可以直接执行：注意到他是确定性的！所以其实这种形式化模型是可以直接当成 Golden model 跑的。

  Sail 和内存模型都可以直接嵌入 z3，小型具体程序的结果可以用 z3 检查是否是合法的：*利好 Fuzzing！*。

  *Lean 本身的内核很小！* 一个定理证明器其实很简单，可以让 LLM 现场制造一个咱们自己的，用 Lean 实现。就像上述的 _翻译器_，其可靠性 (Soundness) 可以用 Lean 证明。#semi[无须_完备性 (Completeness)_。]
]

#xyslide[
  == 架构性质证明：refinement layer in-between

  #show: later

  我们可以在架构层进行一些证明。这在无须完整端到端的情况下也是有用的，并且也可以帮助端到端验证。

  E.g. *总线的无死锁性质*

  总线本身的特性：是一个 DAG，路由满足 ...，所有通路满足无依赖。*依赖可能穿过其他组件*，所以接口上需要明确这个 Contract。

  对上这是一个实现细节，对下这是一个 Spec。

  细节实现 $==>$ 架构实现 $==>$ ISA #semi[$==>$ 软件行为 / 编译器正确性]
]

#xyslide[
  #set align(horizon + center)
  == Question time!
  #v(20pt)

  #image("./look.png", width: 120pt)
]

#xyslide[
  #set align(center + horizon)
  == After time discussions: Soudness, UB, 软件验证和 Refinement chain
]
