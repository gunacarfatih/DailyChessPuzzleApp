export function isRecord(
  value: unknown,
): value is Record<string, unknown> {
  return typeof value === 'object' &&
    value !== null &&
    !Array.isArray(value);
}

export function isString(
  value: unknown,
): value is string {
  return typeof value === 'string';
}

export function isNonEmptyString(
  value: unknown,
): value is string {
  return isString(value) && value.trim().length > 0;
}

export function isBoolean(
  value: unknown,
): value is boolean {
  return typeof value === 'boolean';
}

export function isFiniteNumber(
  value: unknown,
): value is number {
  return typeof value === 'number' &&
    Number.isFinite(value);
}

export function isInteger(
  value: unknown,
): value is number {
  return isFiniteNumber(value) &&
    Number.isSafeInteger(value);
}

export function isNonNegativeInteger(
  value: unknown,
): value is number {
  return isInteger(value) && value >= 0;
}

export function isPositiveInteger(
  value: unknown,
): value is number {
  return isInteger(value) && value > 0;
}

export function isGuid(
  value: unknown,
): value is string {
  return isString(value) &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i
      .test(value);
}

export function isDateTime(
  value: unknown,
): value is string {
  return isString(value) &&
    /^\d{4}-\d{2}-\d{2}T/.test(value) &&
    Number.isFinite(Date.parse(value));
}

export function isUciMove(
  value: unknown,
): value is string {
  return isString(value) &&
    /^[a-h][1-8][a-h][1-8][qrbn]?$/.test(value);
}

export function isArrayOf<T>(
  value: unknown,
  validate: (item: unknown) => item is T,
): value is T[] {
  return Array.isArray(value) &&
    value.every(validate);
}

export function isNullable<T>(
  value: unknown,
  validate: (item: unknown) => item is T,
): value is T | null {
  return value === null || validate(value);
}

export function isOptional<T>(
  value: unknown,
  validate: (item: unknown) => item is T,
): value is T | undefined {
  return value === undefined || validate(value);
}

export function isNull(
  value: unknown,
): value is null {
  return value === null;
}
