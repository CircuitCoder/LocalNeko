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

#slide[
  #align(center + horizon)[
    #text(size: 2em, weight: "bold")[Memory Order!]

    #show: later

    #ruby[What][啥玩意儿]，#ruby[Why][为嘛]，#ruby[How][咋整]
  ]
]

#slide[
  #set align(center)
  #image("./tm.jpg", width: auto)
  #show: later
  #place(
    center + top,
    shadowed(inset: 20pt, radius: 10pt, color: black)[
      #align(left)[
        ```cpp
        *ptr = 1;
        int value = *ptr; // 1!
        ```
      ]
    ]
  )
]

#slide[
  #grid(
    columns: (1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr, 1fr),
    gutter: 0pt,
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
    image("./tm.jpg"),
  )
  #grid(
    columns: (1fr, 1fr),
    only("2-", image("./zen6.png")),
    only("3-", image("./tilelink.png", height: 250pt)),
  )
]

#slide[
  == Motivation

  #v(2em)

  - 用于通信+控制: 地址之间的访存操作关系和地址内的关系同样重要
  - 重叠访问 (Instruction/Memory-level parallelism)
  - 乱序执行
]

#slide[
  == Flag-release
  #grid(
    columns: (auto, 1fr)
  )[
    #set align(horizon)
    ```cpp
    // Producer
    for (int i = 0; i < N; ++i)
      data[i] = compute(i);
    *done = true;

    // Consumer
    while (!*done) { /* Spin */ }
    for (int i = N-1; i >= 0; --i)
      consume(data[i]);
    ```
  ][
    #show: later
    #image("blackwell.png")
  ]
]

#slide[
  == Flag-release
  #set align(horizon)
  ```cpp
  // Producer
  for (int i = 0; i < N; ++i)
    data[i] = compute(i);
  done->store(true, std::memory_order_release);

  // Consumer
  while (!done->load(std::memory_order_acquire)) { /* Spin */ }
  for (int i = N-1; i >= 0; --i)
    consume(data[i]);
  ```
]

#slide[
  == Flag-release
  #set align(horizon)
  ```cpp
  // Producer
  for (int i = 0; i < N; ++i)
    data[i] = compute(i);
  std::atomic_thread_fence(std::memory_order_release);
  *done = true;

  // Consumer
  while (!*done) { /* Spin */ }
  std::atomic_thread_fence(std::memory_order_acquire);
  for (int i = N-1; i >= 0; --i)
    consume(data[i]);
  ```
]
#slide[
  == Formulation

  #v(2em)

  定义*内存操作*以及操作的*结果*。

  #show: later

  - 读，写，原子操作（RMW）
  - Fences / Barriers: 做出额外的访问顺序限制

  /*
  #show: later

  一般会定义一个或数个“顺序”（可能是每个地址，也可能是全局的，不一定对应 *真实在硬件上发生的时间*！但是直觉上可以那么理解），读取会读到“修改序”
  */
]

#slide[
  == Formulation

  #v(2em)

  定义*内存操作*以及操作的*结果*。

  - Language-level: 虚拟机 (#only("1")[C++11]#only("2-")[*C++11 (RC11)*])
  - ISA-level: Axiomatic / Operational
    - Axiomatic: "所有内存访问构成一个偏序，符合 12345 个规则，读取的结果和最终内存中的结果应该如何计算"
    - Operational: "总线连接多级 Cache，各个级别的总线允许请求部分交换顺序"

  #show: later

  #v(2em)

  Axiomatic model 更容易做软件验证 (Refinement 关系)，Operational model 和硬件设计关系更紧密。
]

#slide[
  == Construction

  #v(2em)

  定义内存模型是一个多方 Tug-of-war: 硬件复杂度 (总线 vs. Endpoint) vs. 软件性能 vs. 代码复杂度 vs. 静态分析能力

  #only("2-3")[
    #place(
      center + top,
      shadowed(inset: 20pt, radius: 10pt, color: black)[
        #set align(left)
        允许所有访存任意交换顺序？
        - 允许任意交错的乱序执行
        - *允许不保证顺序的总线设计 (e.g. NoC adaptive routing / escape channels, serdes 重传, 更便宜的 Arbiter)*

        #only("3")[
          编译器只能遍地插入 Barrier
        ]
      ]
    )
  ]
]

#slide[
  == Construction

  #v(2em)

  定义内存模型是一个多方 Tug-of-war: 硬件复杂度 (总线 vs. Endpoint) vs. 软件性能 vs. 代码复杂度 vs. 静态分析能力

  #grid(
    columns: (auto, 1fr)
  )[
    - 顺序一致：一个内存，不同延迟
    #show: later
    - X86-TSO: Store buffer
    #show: later
    - ARM, RISC-V: 弱内存序
    - POWER, NVIDIA PTX: 丧失部分一致性
  ][
    #only("2")[
      ```cpp
      *ptr_w = 1;
      int r = *ptr_r;
      ```

      允许在其他人看起来 `ptr_w` 的写入发生在 `ptr_r` 之后，但是在这个硬件线程自己看起来 `ptr_w` 写入是立即完成也就是可以读出来的。
    ]
    #only("4-")[
      #cetz.canvas({
        import cetz.draw: *

        let box-style = (
          fill: luma(248),
          stroke: 0.7pt + luma(60),
          radius: 4pt,
        )

        let node(pos, name, title, subtitle: none) = {
          content(
            pos,
            name: name,
            frame: "rect",
            padding: (x: 10pt, y: 6pt),
            ..box-style,
            align(center)[
              #strong(title)
              #if subtitle != none [
                \ #text(size: 8pt, fill: luma(90), subtitle)
              ]
            ],
          )
        }

        // Nodes (top = strongest, bottom = weakest)
        node((0, 6), "sc", "顺序一致 (SC)", subtitle: "全序 w/ Program order")
        node((0, 4), "tso", "x86-TSO", subtitle: "放松 Store -> Load (SB)")
        node((0, 2), "rvwmo", "RVWMO / ARMv8–v9", subtitle: "rMCA + deps")

        node((-3.2, -0.5), "nonmca", "POWER / NVIDIA PTX", subtitle: "- MCA / deps / 因果传递性")
        node((3.2, -0.5), "rc11", "C++11 / RC11", subtitle: "- MCA / deps")

        // Strength arrows (stronger -> weaker)
        let edge-style = (stroke: 0.8pt + luma(80), mark: (end: "stealth", fill: luma(80), scale: 0.7))

        line("sc.south", "tso.north", ..edge-style)
        content((0.2, 5.0), anchor: "west", text(size: 8pt, fill: luma(100))[- store buffers])

        line("tso.south", "rvwmo.north", ..edge-style)
        content((0.2, 3.0), anchor: "west", text(size: 8pt, fill: luma(100))[- L→L, L→S, S→S reordering])

        line("rvwmo.south", "nonmca.north", ..edge-style)
        content((-1.8, 0.9), anchor: "east", text(size: 8pt, fill: luma(100))[non-MCA (IRIW/WRC)])

        line("rvwmo.south", "rc11.north", ..edge-style)
        content((1.8, 0.9), anchor: "west", text(size: 8pt, fill: luma(100))[compiler-level / no deps])

        // Side strength indicator
        line((-7.2, 6.2), (-7.2, -0.8), stroke: 0.6pt + luma(130), mark: (start: "stealth", end: "stealth", fill: luma(130), scale: 0.6))
        content((-7.4, 6.2), anchor: "east", text(size: 8pt, fill: luma(100))[Stronger])
        content((-7.4, -0.8), anchor: "east", text(size: 8pt, fill: luma(100))[Weaker])
      })
    ]
  ]
]

#slide[
  == #strike[C++ 人人爱]

  #v(2em)

  #grid(
    columns: (1fr, auto),
    gutter: 2em,
  )[
    允许两个同地址的读取换顺序读到其他线程的写入？#footnote[局部顺序通过 LDQ / STQ snooping 保证]

    #show: later

    很多现代编程语言都用 LLVM 作为编译器后端。LLVM 的优化器基本是对着 C++ 内存模型写的。而且所有 ISA 都必须至少有效支持 C 编译器。

    $"C++" => "ISA 内存模型" => "硬件设计"$
  ][
    ```cpp
    void t1(int *ptr) {
      int a = *ptr;
      int b = *ptr;
      // a == 2 && b == 1?
    }

    void t2(int *ptr) {
      *ptr = 1;
      *ptr = 2;
    }
    ```
  ]
]

#slide[
  == Case 1: 总线消息要求

  #v(2em)

  咱们的实现中，要求了总线上的消息按顺序传递。因此：
  - 无须本地做相同地址的 CAM 比较，等待完成
  - L1 更少的 Book keeping: 外部系统可以认为是顺序一致的

  #show: later

  #text(size: 2em)[*BUT*]

  #show: later

  - RoCEv2: 顺序接受 / 重传 + Ethernet PFC $=>$ 发送方需要缓冲区，需要低概率丢包链路，链路聚合需要保证 Per-flow 稳定路由
  #show: later
  - AXI interface: 对接到读写分离的总线上时，需要在桥上做 WAR / RAW snoop
  #show: later
  - NoC: 确定性路由和仲裁，排队，有更大死锁风险
]

#slide[
  == Case 2: 可靠写入回应

  #v(2em)

  写入回应：这个写入在特定范围内已经可见了！
  - 硬件处理：写回占用 MSHR
  - 软件处理：`MEMBAR`

  #show: later

  *无可靠写回应*: Barrier 需要作为真实的总线操作传递下去。会导致 Crossbar 的实现变得复杂得多。
  - CHI a 中定义了 Barrier，但是在 CHI b 中弃用了。
  - PCIe posted writes: 无回应。
  - 丧失顺序传递的系统中，基本无法处理一致性。所以可靠写回应和顺序传递基本必须二选一。
]

#slide[
  == Software prespective

  #v(2em)

  #grid(
    columns: (1fr, auto),
    gutter: 2em,
  )[
    软件视角上基本注意两件事请就是安全的：
    1. 多用 Release consistency (std::memory_order_release, std::memory_order_acquire 及其类似物)。编译器会帮忙把所有东西修好。丧失 Release consistency 的特例下，也会有别的机制补偿。
      - 四个等级的顺序要求：SeqCst > Acq <> Rel > Relaxed
      - 两个 Flavor：挂在 Atomic 访问上，以及挂在一个 Fence 上
    2. 不要假设因果性！显式通过 Fence 把写入 ”推“ 到更大的范围内。
  ][
    #only("2-")[
      ```cpp
      void t1() {
        *flag_1 = 1;
      }
      void t2() {
        while (*flag_1 == 0) {}
        *flag_2 = 1;
      }
      void t3() {
        while (*flag_2 == 0) {}
        assert(*flag_1 == 1); // No!
      }
      ```
    ]
  ]
]

#slide[
  == Verification

  #v(2em)

  软件 Verification：完整的 C/C++ workload 联合验证可能是困难的，不过 Race 规避是可以保证的。
  - 把大块儿的读写变成单独一个变量的读写。通过这一个变量的读写结果”模拟“更大块儿代码的依赖关系。减少线程数量。
  - Model checker: GenMC: https://plv.mpi-sws.org/genmc/
  - ITP: Iris separation logic framework: https://iris-project.org/

  #show: later

  #v(2em)

  Herd7 suite: Litmus7, Diy7, Cat language etc：不推荐直接用于大块程序的验证。Herd7 框架是针对建模硬件而设计的，为了能支持用户可定义的规则，并没有很特化的 Checker 算法，因此只能支持比较小的测例。
]

#slide[
  #set align(horizon + center)
  == Question time!
  #v(20pt)

  #image("./look.png", width: 120pt)
]
