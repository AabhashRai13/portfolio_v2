interface Spring {
  at: number;
  speed: number;
}

const slice = 0.004;

function settle(spring: Spring, target: number, seconds: number, stiffness: number, damping: number): void {
  for (let left = seconds; left > 0; left -= slice) {
    const time = Math.min(left, slice);
    spring.speed += ((target - spring.at) * stiffness - spring.speed * damping) * time;
    spring.at += spring.speed * time;
  }
}

/** Lets a phone hang from springs, like the one on the first screen. */
export function hang(phone: HTMLElement): { push(way: number): void; restAt(degrees: number): void } {
  const lean: Spring = { at: 0, speed: 0 };
  const tilt: Spring = { at: 0, speed: 0 };
  let rest = 0;
  let last: number | undefined;
  let isMoving = false;

  function draw(now: number): void {
    const seconds = Math.min(0.05, (now - (last ?? now - 16)) / 1000);
    last = now;
    settle(lean, 0, seconds, 60, 11);
    settle(tilt, rest, seconds, 70, 13);
    phone.style.transform = `translate3d(0, ${lean.at * -26}px, 0) rotateX(${lean.at * -8}deg) rotateY(${lean.at * 20 + tilt.at / 2}deg) rotateZ(${tilt.at}deg)`;
    isMoving = Math.abs(lean.speed) + Math.abs(tilt.speed) + Math.abs(lean.at) + Math.abs(tilt.at - rest) > 0.01;
    if (isMoving) requestAnimationFrame(draw);
    else last = undefined;
  }

  function move(): void {
    if (isMoving) return;
    isMoving = true;
    requestAnimationFrame(draw);
  }

  return {
    push(way) {
      lean.speed += way * 4.2;
      move();
    },
    restAt(degrees) {
      rest = degrees;
      move();
    },
  };
}
