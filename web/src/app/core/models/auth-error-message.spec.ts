import { ApiError } from './api-error';
import { authErrorMessage } from './auth-error-message';

describe('Authentication error messages', () => {
  it('should handle invalid credentials', () => {
    expect(authErrorMessage(
      new ApiError('authentication', 401),
    )).toBe('Giriş bilgilerinizi kontrol edin.');
  });

  it('should handle rate limiting', () => {
    expect(authErrorMessage(
      new ApiError('api', 429),
    )).toContain('Çok fazla istek');
  });

  it('should handle connection errors', () => {
    expect(authErrorMessage(
      new ApiError('connection', 0),
    )).toBe('Sunucuya bağlanılamadı.');
  });

  it('should handle expired sessions', () => {
    expect(authErrorMessage(
      new ApiError(
        'authentication',
        401,
        'AUTH_SESSION_EXPIRED',
      ),
    )).toContain('Oturumunuz sona erdi');
  });

  it('should handle server errors', () => {
    expect(authErrorMessage(
      new ApiError('api', 503),
    )).toBe('Sunucu şu anda hizmet veremiyor.');
  });

  it('should not expose raw internal error messages', () => {
    expect(authErrorMessage(
      new Error('Internal database exception'),
    )).not.toContain('Internal database exception');
  });
});