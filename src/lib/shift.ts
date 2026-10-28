import type { Shift } from '@/types/api'

export const shiftTotalSales = (s: Shift) => s.cash_sales + s.non_cash_sales
