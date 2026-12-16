export function getUserInitials(username: string): string {
  return username.trim().slice(0, 2).toUpperCase();
}
