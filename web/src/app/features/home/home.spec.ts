import { getTranslocoTestingModule } from '../../core/i18n/transloco-testing';
import { BonusApi } from '../../core/services/bonus-api';
import { createLockedBonus } from '../../core/testing/bonus-response-fixture';
import { of as bonusTestOf } from 'rxjs';
import { provideMockChessboardRenderer } from '../../core/testing/mock-chessboard-renderer';
import { TestBed } from '@angular/core/testing';
import { provideRouter } from '@angular/router';
import { Home } from './home';

describe('Home', () => {
  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [getTranslocoTestingModule(), Home],
      providers: [
        {
          provide: BonusApi,
          useValue: {
            getStatus: () => bonusTestOf(createLockedBonus()),
          },
        },
        provideRouter([]),
        provideMockChessboardRenderer(),
      ],
    }).compileComponents();
  });

  it('should create the home page', () => {
    const fixture = TestBed.createComponent(Home);
    expect(fixture.componentInstance).toBeTruthy();
  });

  it('should render the welcome heading', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('h1').textContent
    ).toContain('Checkrix');
  });

  it('should render the chessboard', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector('app-chessboard')
    ).not.toBeNull();
  });

  it('should link to the daily puzzle', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement.querySelector(
        'a[href="/puzzle/daily"]'
      )
    ).not.toBeNull();
  });

  it('should render three statistic cards', () => {
    const fixture = TestBed.createComponent(Home);
    fixture.detectChanges();

    expect(
      fixture.nativeElement
        .querySelectorAll('.statistic-card').length
    ).toBe(3);
  });
});