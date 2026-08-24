.syntax unified
.thumb_func
.cpu cortex-m4
.global kursova

.data
operands:
    .word -1, -9      // X1 = -9
    .word 0, 10       // X2 = 10
    .word 0, 31       // X3 = 31
    .word -1, -21     // X4 = -21
result:
    .word 0, 0        // Місце для результату

.equ ZK_NUM, 3407

kursova:
    push {lr}

    ldr r10, =operands
    ldrd r0, r1, [r10, #0]   // R0:R1 = X1
    ldrd r2, r3, [r10, #8]   // R2:R3 = X2
    ldrd r4, r5, [r10, #16]  // R4:R5 = X3
    ldrd r6, r7, [r10, #24]  // R6:R7 = X4

    bl calculate
    bl apply_correction

    ldr r10, =result
    strd r0, r1, [r10, #0]   // Запис результату

    pop {pc}

calculate:
    push {r4-r7, lr}

    adds r1, r1, #1          // X1 + 1 (молодша частина)
    adc r0, r0, #0           // X1 + 1 (старша частина)

    subs r1, r1, r3          // (X1 + 1) - X2 (молодша)
    sbc r0, r0, r2           // (X1 + 1) - X2 (старша)

    lsrs r0, r0, #1          // (X1 + 1 - X2) / 2
    rrx r1, r1
    lsrs r0, r0, #1          // (X1 + 1 - X2) / 4 (L)
    rrx r1, r1

    and r4, r4, r6           // X3 & X4 (старша)
    and r5, r5, r7           // X3 & X4 (молодша)

    mvn r4, r4               // ~(X3 & X4) (старша)
    mvn r5, r5               // ~(X3 & X4) (молодша)

    adds r5, r5, r5          // ~(X3 & X4) * 2 (молодша)
    adc r4, r4, r4           // ~(X3 & X4) * 2 (старша)
    adds r5, r5, r5          // ~(X3 & X4) * 4 (молодша, R)
    adc r4, r4, r4           // ~(X3 & X4) * 4 (старша, R)

    and r1, r1, r5           // L & R (молодша)
    and r0, r0, r4           // L & R (старша)

    subs r1, r1, #1          // (L & R) - 1 (молодша)
    sbc r0, r0, #0           // (L & R) - 1 (старша)

    pop {r4-r7, pc}

apply_correction:
    push {r2, r3, lr}

    bvc skip_overflow        // Перехід, якщо немає переповнення (V=0)
    lsrs r0, r0, #1          // Зсув Rx праворуч на 1
    rrx r1, r1               // Зсув Ry праворуч через Carry
    orr r0, r0, #(1 << 31)   // Відновлення знаку

skip_overflow:
    cmp r1, #0               // Перевірка Ry == 0
    bne proceed_step         // Якщо Ry != 0, йдемо далі

    movw r2, ZK_NUM
    bfi r1, r2, #16, #16     // Запис ZK_NUM у старші біти Ry

proceed_step:
    movw r2, ZK_NUM
    adds r0, r0, r2          // Rx + ZK

    lsr r2, r0, #30          // Виділення двох старших бітів з Rx
    cmp r2, #1               // Перевірка на '01'
    beq shift_right
    cmp r2, #2               // Перевірка на '10'
    beq shift_right
    b finish_corr            // Завершення

shift_right:
    lsrs r0, r0, #1          // зсув Rx праворуч
    rrx r1, r1               // зсув Ry праворуч

finish_corr:
    pop {r2, r3, pc}

