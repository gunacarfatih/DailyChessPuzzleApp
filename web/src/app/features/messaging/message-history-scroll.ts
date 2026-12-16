import {
  AfterViewInit,
  Directive,
  ElementRef,
  OnDestroy,
  inject,
} from '@angular/core';

@Directive({
  selector: '[appMessageHistoryScroll]',
  standalone: true,
})
export class MessageHistoryScroll implements AfterViewInit, OnDestroy {
  private readonly host = inject(ElementRef<HTMLElement>).nativeElement;
  private observer?: MutationObserver;
  private resizeObserver?: ResizeObserver;
  private frame = 0;
  private pinned = true;

  private readonly onScroll = (): void => {
    const distance =
      this.host.scrollHeight -
      this.host.clientHeight -
      this.host.scrollTop;

    this.pinned = distance <= 80;
  };

  private scheduleScroll(): void {
    if (!this.pinned) return;

    cancelAnimationFrame(this.frame);

    this.frame = requestAnimationFrame(() => {
      if (this.pinned && this.host.isConnected) {
        this.host.scrollTop = this.host.scrollHeight;
      }
    });
  }

  ngAfterViewInit(): void {
    this.host.addEventListener('scroll', this.onScroll, {
      passive: true,
    });

    this.observer = new MutationObserver(() => {
      this.scheduleScroll();
    });

    this.observer.observe(this.host, {
      childList: true,
      subtree: true,
      characterData: true,
    });

    this.resizeObserver = new ResizeObserver(() => {
      this.scheduleScroll();
    });

    this.resizeObserver.observe(this.host);

    this.scheduleScroll();
  }

  ngOnDestroy(): void {
    cancelAnimationFrame(this.frame);
    this.observer?.disconnect();
    this.resizeObserver?.disconnect();
    this.host.removeEventListener('scroll', this.onScroll);
  }
}