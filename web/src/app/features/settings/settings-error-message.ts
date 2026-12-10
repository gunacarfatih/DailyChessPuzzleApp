import { ApiError } from '../../core/models/api-error';
import { SettingsOutcome } from './settings-store';

const messages: Readonly<Record<string, string>> = {
  INVALID_CURRENT_PASSWORD: 'Mevcut şifreniz yanlış.',
  INVALID_CREDENTIALS: 'Girilen bilgiler doğrulanamadı.',
  CURRENT_PASSWORD_REQUIRED: 'Mevcut şifrenizi girin.',
  INVALID_PASSWORD_LENGTH: 'Şifre 8 ile 128 karakter arasında olmalıdır.',
  PASSWORD_ALREADY_SET: 'Hesabınızın zaten bir şifresi var.',
  PASSWORD_NOT_SET: 'Önce hesabınız için bir şifre oluşturun.',
  INVALID_EMAIL: 'Geçerli bir e-posta adresi girin.',
  EMAIL_ALREADY_EXISTS: 'Bu e-posta adresi kullanılıyor.',
  EMAIL_VERIFICATION_REQUIRED: 'E-posta doğrulaması gerekiyor.',
  EMAIL_CHANGE_REQUEST_REQUIRED: 'Önce doğrulama kodu isteyin.',
  INVALID_VERIFICATION_CODE: 'Doğrulama kodu geçersiz.',
  VERIFICATION_CODE_EXPIRED: 'Doğrulama kodunun süresi doldu.',
  ACCOUNT_DELETION_CODE_REQUIRED: 'Hesap silme kodunu girin.',
  ACCOUNT_DELETION_CODE_EXPIRED: 'Kodun süresi doldu. Yeni kod isteyin.',
  ACCOUNT_DELETION_PASSWORD_LOCKED: 'Çok fazla hatalı deneme yaptınız. Daha sonra tekrar deneyin.',
  INVALID_ACCOUNT_DELETION_REQUEST: 'Hesap silme bilgileri geçersiz.',
  GOOGLE_EMAIL_MISMATCH: 'Google hesabının e-posta adresi eşleşmiyor.',
  GOOGLE_ACCOUNT_ALREADY_LINKED: 'Hesabınıza zaten bir Google hesabı bağlı.',
  INVALID_GOOGLE_TOKEN: 'Google doğrulaması başarısız.',
  EMAIL_DELIVERY_FAILED: 'E-posta gönderilemedi. Daha sonra tekrar deneyin.',
  AUTH_SESSION_CHANGED: 'Oturumunuz değişti.',
  AUTHENTICATION_REQUIRED: 'Yeniden giriş yapmanız gerekiyor.',
};

export function settingsErrorMessage(
  error: ApiError | null,
): string | null {
  if (!error) {
    return null;
  }

  const code = error.errorCode;

  if (code && Object.hasOwn(messages, code)) {
    return messages[code];
  }

  if (error.status === 429) {
    return 'Çok fazla işlem yaptınız. Bir süre bekleyin.';
  }

  if (error.kind === 'connection') {
    return 'Sunucuya bağlanılamadı.';
  }

  if (error.kind === 'timeout') {
    return 'İstek zaman aşımına uğradı. İşlem sonucunu kontrol edin.';
  }

  if (error.kind === 'invalidResponse') {
    return 'Sunucudan beklenmeyen bir yanıt alındı.';
  }

  if (error.status === 401) {
    return 'Kimlik doğrulaması başarısız.';
  }

  if (error.status === 403) {
    return 'Bu işlemi gerçekleştirme yetkiniz bulunmuyor.';
  }

  return 'İşlem tamamlanamadı. Lütfen tekrar deneyin.';
}

export function settingsSuccessMessage(
  outcome: SettingsOutcome | null,
): string | null {
  switch (outcome) {
    case 'emailCodeSent':
      return 'Yeni e-posta adresinize doğrulama kodu gönderildi.';
    case 'emailChanged':
      return 'E-posta adresiniz değiştirildi. Yeniden giriş yapın.';
    case 'passwordSet':
      return 'Şifreniz başarıyla oluşturuldu.';
    case 'passwordChanged':
      return 'Şifreniz değiştirildi. Yeniden giriş yapın.';
    case 'googleLinked':
      return 'Google hesabınız başarıyla bağlandı.';
    case 'deletionCodeSent':
      return 'Hesap silme kodu e-posta adresinize gönderildi.';
    case 'accountDeleted':
      return 'Hesabınız başarıyla silindi.';
    default:
      return null;
  }
}