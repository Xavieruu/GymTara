export default function Loading({ children }: { children: string }) {
  return <div role="status" className="message">
    {children}
    <span className="loading-line" aria-hidden="true" />
  </div>
}
