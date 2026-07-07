import './SensorCard.css'

export function TemperatureIcon() {
  return (
    <svg className="sensor-icon" viewBox="0 0 24 24" aria-hidden="true">
      <path
        d="M12 3a2 2 0 0 0-2 2v8.1a3.5 3.5 0 1 0 4 0V5a2 2 0 0 0-2-2z"
        fill="none"
        stroke="currentColor"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <circle
        cx="12"
        cy="17.5"
        r="2.25"
        fill="none"
        stroke="currentColor"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  )
}

export function HumidityIcon() {
  return (
    <svg className="sensor-icon" viewBox="0 0 24 24" aria-hidden="true">
      <path
        d="M12 4.5S8 9 8 12.5a4 4 0 0 0 8 0C16 9 12 4.5 12 4.5z"
        fill="none"
        stroke="currentColor"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
    </svg>
  )
}

export function PressureIcon() {
  return (
    <svg className="sensor-icon" viewBox="0 0 24 24" aria-hidden="true">
      <path
        d="M6 16a6 6 0 1 1 12 0"
        fill="none"
        stroke="currentColor"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <line
        x1="12"
        y1="10"
        x2="15"
        y2="13"
        stroke="currentColor"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      <circle cx="12" cy="10" r="0.9" fill="currentColor" />
    </svg>
  )
}

function SensorCard({ title, value, unit, icon, color, encrypted = false }) {
  const hasNumericValue = typeof value === 'number' && !Number.isNaN(value)

  let displayValue
  if (encrypted) {
    // When encrypted (used for temperature > 25°C), we only show "25+".
    displayValue = '25+'
  } else if (hasNumericValue) {
    displayValue = value.toFixed(2)
  } else {
    displayValue = '--'
  }

  return (
    <div className="sensor-card" style={{ borderLeftColor: color }}>
      <div className="card-header">
        <span className="card-icon">{icon}</span>
        <h3>{title}</h3>
      </div>
      <div className="card-value">
        <span className="value" style={{ color }}>{displayValue}</span>
        <span className="unit">{unit}</span>
      </div>
    </div>
  )
}

export default SensorCard

