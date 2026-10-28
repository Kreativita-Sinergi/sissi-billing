import { Toaster } from 'react-hot-toast'

/** Di bawah top bar (72 px) supaya lonceng panggilan tetap bisa diklik. */
export function ToastHost() {
  return <Toaster position="top-right" containerStyle={{ top: 84, right: 16 }} gutter={10} />
}
