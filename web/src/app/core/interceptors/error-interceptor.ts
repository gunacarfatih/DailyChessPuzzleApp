import { HttpInterceptorFn } from '@angular/common/http';
import { catchError, throwError } from 'rxjs';
import { ApiError } from '../models/api-error';

export const errorInterceptor: HttpInterceptorFn = (
  request,
  next,
) => {
  return next(request).pipe(
    catchError((error: unknown) =>
      throwError(() => ApiError.fromUnknown(error)),
    ),
  );
};