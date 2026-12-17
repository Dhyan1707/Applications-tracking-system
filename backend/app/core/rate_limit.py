import time
from collections import defaultdict, deque
from threading import Lock
from fastapi import HTTPException, Request, status
from app.core.config import get_settings


class SlidingWindowRateLimiter:
    """Thread-safe per-IP sliding-window rate limiter (process-local fallback)."""

    def __init__(self) -> None:
        self._hits: dict[str, deque[float]] = defaultdict(deque)
        self._lock = Lock()

    def check(self, key: str, limit: int, window_seconds: int = 60) -> None:
        now = time.monotonic()
        cutoff = now - window_seconds
        with self._lock:
            q = self._hits[key]
            while q and q[0] < cutoff:
                q.popleft()
            if len(q) >= limit:
                raise HTTPException(
                    status_code=status.HTTP_429_TOO_MANY_REQUESTS,
                    detail="Too many requests. Please wait a moment and try again.",
                )
            q.append(now)


rate_limiter = SlidingWindowRateLimiter()


async def enforce_rate_limit(request: Request) -> None:
    settings = get_settings()
    client_ip = request.client.host if request.client else "unknown"
    rate_limiter.check(f"api:{client_ip}", limit=settings.RATE_LIMIT_PER_MINUTE)
