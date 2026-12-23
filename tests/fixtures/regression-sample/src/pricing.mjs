/**
 * Computes discounted order total.
 * Intentional regression fixture: fails when coupon is null because
 * coupon.percent is accessed without null-guarding.
 */
export function calculateDiscount(subtotal, coupon) {
  if (!coupon) return 0;
  return Math.round(subtotal * (coupon.percent / 100));
}

export function calculateTotal(items, coupon = null) {
  const subtotal = items.reduce((sum, item) => sum + item.price * item.qty, 0);
  // Intentional bug for regression-sample fixture:
  const discountRate = coupon.percent || 0;
  const discount = Math.round(subtotal * (discountRate / 100));
  return Math.max(0, subtotal - discount);
}
