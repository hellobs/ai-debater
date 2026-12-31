/** 渲染错误兜底：任何组件抛异常都不至于整页白屏（此前拆题台引擎一崩整站就没了）。 */
import { Component } from 'react'
import type { ErrorInfo, ReactNode } from 'react'

interface Props {
  children: ReactNode
}

interface State {
  error: Error | null
}

export default class ErrorBoundary extends Component<Props, State> {
  state: State = { error: null }

  static getDerivedStateFromError(error: Error): State {
    return { error }
  }

  componentDidCatch(error: Error, info: ErrorInfo) {
    // 控制台留全栈，方便定位
    console.error('界面渲染出错：', error, info)
  }

  render() {
    if (!this.state.error) return this.props.children
    return (
      <div className="crash">
        <div className="crash-card">
          <h2>界面渲染出错</h2>
          <p className="muted">出错原因：{String(this.state.error?.message ?? this.state.error)}</p>
          <p className="hint">刷新页面一般可以恢复；如果反复出现，把上面这行原因发给维护者。</p>
          <div className="prep-actions">
            <button className="btn-primary" onClick={() => location.reload()}>刷新页面</button>
            <button className="btn-ghost" onClick={() => this.setState({ error: null })}>重试</button>
          </div>
        </div>
      </div>
    )
  }
}
