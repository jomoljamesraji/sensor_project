import { LineChart, Line, XAxis, YAxis, CartesianGrid, Tooltip, ResponsiveContainer } from 'recharts'
import './Chart.css'

function Chart({ data, dataKey, title, color, unit }) {
  return (
    <div className="chart-container">
      <h3 className="chart-title">{title}</h3>
      <ResponsiveContainer width="100%" height={250}>
        <LineChart data={data} margin={{ top: 5, right: 20, left: 0, bottom: 5 }}>
          <CartesianGrid strokeDasharray="3 3" stroke="rgba(148, 163, 184, 0.35)" />
          <XAxis
            dataKey="time"
            stroke="#6b7280"
            style={{ fontSize: '0.76rem' }}
          />
          <YAxis
            stroke="#6b7280"
            style={{ fontSize: '0.76rem' }}
            domain={['auto', 'auto']}
          />
          <Tooltip
            contentStyle={{
              backgroundColor: 'rgba(15, 23, 42, 0.98)',
              border: '1px solid rgba(59, 130, 246, 0.8)',
              borderRadius: '10px',
              boxShadow: '0 10px 30px rgba(15, 23, 42, 0.9)',
              color: '#e5e7eb',
            }}
            labelStyle={{ color: '#9ca3af', fontSize: '0.75rem' }}
            formatter={(value) => [`${value.toFixed(2)} ${unit}`, title]}
          />
          <Line 
            type="monotone" 
            dataKey={dataKey} 
            stroke={color} 
            strokeWidth={3}
            dot={{ fill: color, r: 4 }}
            activeDot={{ r: 6 }}
          />
        </LineChart>
      </ResponsiveContainer>
    </div>
  )
}

export default Chart

