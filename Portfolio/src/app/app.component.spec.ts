import { TestBed } from '@angular/core/testing';
import { AppModule } from './app.module';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { AppComponent } from './app.component';
import { LanguageService } from './services/language.service';

describe('AppComponent', () => {
  beforeEach(() => {
    localStorage.removeItem('portfolio.lang');
    TestBed.configureTestingModule({
      imports: [AppModule],
      providers: [provideHttpClientTesting()],
    });
  });
  afterEach(() => localStorage.removeItem('portfolio.lang'));

  it('renders the portfolio router outlet', () => {
    const fixture = TestBed.createComponent(AppComponent);
    fixture.detectChanges();
    expect(fixture.componentInstance.title).toBe('Portfolio');
    expect(fixture.nativeElement.querySelector('router-outlet')).toBeTruthy();
  });

  it('restores Spanish and persists a switch to English', () => {
    localStorage.setItem('portfolio.lang', 'es');
    TestBed.createComponent(AppComponent).detectChanges();
    const language = TestBed.inject(LanguageService);
    expect(document.documentElement.lang).toBe('es');
    language.toggle();
    expect(document.documentElement.lang).toBe('en');
    expect(localStorage.getItem('portfolio.lang')).toBe('en');
  });
});
