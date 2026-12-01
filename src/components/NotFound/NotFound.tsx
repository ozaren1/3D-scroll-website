"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";
import { ArrowRight } from "../Icon/Icon";
import styles from "./NotFound.module.scss";

// Cyrillic addresses arrive percent-encoded; a malformed one is shown as it came.
function readable(path: string) {
  try {
    return decodeURI(path);
  } catch {
    return path;
  }
}

// "Lost frame": a broadcast test card with a glitching 404, the address that was asked for,
// and two ways back.
export default function NotFound() {
  const path = usePathname();

  return (
    <section className={styles.lost} aria-labelledby="lost-title">
      <div className={styles.hudTop} aria-hidden="true">
        <span className="hud">ERROR 404 // SIGNAL LOST</span>
        <span className={`${styles.rec} hud`}>TC 00:00:04:04</span>
      </div>

      <div className={styles.screen} aria-hidden="true">
        <div className={styles.bars}>
          {Array.from({ length: 7 }, (_, i) => (
            <span key={i} />
          ))}
        </div>
        <div className={styles.noise} />
        <span className={`${styles.code} display glitch is-glitching`} data-text="404">
          404
        </span>
        <span className={`${styles.noSignal} hud`}>NO SIGNAL</span>
      </div>

      <div className={styles.text}>
        <h1 id="lost-title" className={`${styles.title} display`}>
          Кадр <span className="accent">потерян</span>
        </h1>
        <p className={styles.lead}>
          Такой страницы нет: ссылка устарела или в адресе опечатка. Вернитесь на главную или посмотрите работы.
        </p>
        {path && (
          <p className={`${styles.path} hud`}>
            <span>REQUEST //</span> {readable(path)}
          </p>
        )}
        <div className={styles.actions}>
          <Link href="/" className="btn btn-primary">
            На главную
          </Link>
          <Link href="/works" className="btn btn-ghost">
            Все работы <ArrowRight />
          </Link>
        </div>
      </div>
    </section>
  );
}
