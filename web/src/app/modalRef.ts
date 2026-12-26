// React 19 runs ref cleanup before removing the dialog. Calling close() while
// it is still connected lets the browser return focus to the opener.
export function modalRef(dialog: HTMLDialogElement | null) {
  if (!dialog) return
  dialog.showModal()
  dialog.querySelector<HTMLElement>('[data-initial-focus]')?.focus()
  return () => dialog.close()
}
