import {
  isAccountEmail,
  isAccountPassword,
  isCurrentPassword,
  isAccountCode,
} from '../../core/models/account-request';

export function validateEmailChange(
  email: string,
  currentEmail: string | null,
  password: string,
): string | null {
  if (!isAccountEmail(email)) {
    return 'Geçerli bir e-posta adresi girin.';
  }

  if (
    email.trim().toLowerCase() ===
    currentEmail?.trim().toLowerCase()
  ) {
    return 'Yeni e-posta mevcut adresinizden farklı olmalıdır.';
  }

  if (!isCurrentPassword(password)) {
    return 'Mevcut şifrenizi girin.';
  }

  return null;
}

export function validateNewPassword(
  password: string,
  confirmation: string,
): string | null {
  if (!isAccountPassword(password)) {
    return 'Şifre 8 ile 128 karakter arasında olmalıdır.';
  }

  if (password !== confirmation) {
    return 'Şifreler eşleşmiyor.';
  }

  return null;
}

export function validatePasswordChange(
  currentPassword: string,
  newPassword: string,
  confirmation: string,
): string | null {
  if (!isAccountPassword(currentPassword)) {
    return 'Geçerli mevcut şifrenizi girin.';
  }

  if (currentPassword === newPassword) {
    return 'Yeni şifre mevcut şifrenizden farklı olmalıdır.';
  }

  return validateNewPassword(newPassword, confirmation);
}

export function validateDeletion(
  hasPassword: boolean,
  password: string,
  code: string,
  confirmed: boolean,
): string | null {
  if (!confirmed) {
    return 'Hesap silme işlemini onaylamanız gerekiyor.';
  }

  if (hasPassword && !isCurrentPassword(password, 1024)) {
    return 'Mevcut şifrenizi girin.';
  }

  if (!hasPassword && !isAccountCode(code)) {
    return '6 haneli doğrulama kodunu girin.';
  }

  return null;
}