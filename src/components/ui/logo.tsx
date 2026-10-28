import logoUrl from '@/assets/sissi-logo.svg'
import markUrl from '@/assets/sissi-mark.svg'

export function SissiLogo({ height = 28, mark = false, className }: { height?: number; mark?: boolean; className?: string }) {
  return <img src={mark ? markUrl : logoUrl} alt="Sissi" style={{ height }} className={className} draggable={false} />
}
