import { useState, useEffect } from 'react'
import mqtt from 'mqtt'
import SensorCard, { TemperatureIcon, HumidityIcon, PressureIcon } from './components/SensorCard'
import Chart from './components/Chart'
import './App.css'

// Determine backend server URL.
// If VITE_SERVER_URL is not set, or is set to localhost while the page is
// being opened via a LAN IP (e.g. 192.168.x.x:3000), fall back to using the
// current hostname with port 5000 so the dashboard works from other devices.
const envServerUrl = import.meta.env.VITE_SERVER_URL

const SERVER_URL = (!envServerUrl || envServerUrl.includes('localhost'))
  ? `http://${window.location.hostname}:5000`
  : envServerUrl

// MQTT configuration: by default we assume a broker with WebSocket support is
// running on the same host as the dashboard, port 9001. These values can be
// overridden via Vite env vars when needed.
const envMqttUrl = import.meta.env.VITE_MQTT_URL
const MQTT_URL = (envMqttUrl && envMqttUrl.trim().length > 0)
  ? envMqttUrl
  : `ws://${window.location.hostname}:9001`

const MQTT_TOPIC = import.meta.env.VITE_MQTT_TOPIC || 'sensors/jomol/room1'

// MQTT authentication for the browser client. These defaults match the
// backend and Mosquitto configuration on the Pi.
const MQTT_USERNAME = import.meta.env.VITE_MQTT_USERNAME || 'jomol'
const MQTT_PASSWORD = import.meta.env.VITE_MQTT_PASSWORD || '123456'

// Encryption key must match the Python backend
const ENCRYPTION_KEY = 'jomol_sensor_key'

function decryptTemperature(ciphertext) {
  if (typeof ciphertext !== 'string') return null

  try {
    // Convert URL-safe base64 to standard base64
    const normalized = ciphertext.replace(/-/g, '+').replace(/_/g, '/')
    const binaryString = atob(normalized)

    const keyBytes = new TextEncoder().encode(ENCRYPTION_KEY)
    const cipherBytes = new Uint8Array(binaryString.length)
    for (let i = 0; i < binaryString.length; i += 1) {
      cipherBytes[i] = binaryString.charCodeAt(i)
    }

    const plainBytes = cipherBytes.map((b, i) => b ^ keyBytes[i % keyBytes.length])
    const plainString = new TextDecoder().decode(plainBytes)
    const value = parseFloat(plainString)
    return Number.isNaN(value) ? null : value
  } catch (error) {
    console.error('Failed to decrypt temperature:', error)
    return null
  }
}

function App() {
  const [sensorData, setSensorData] = useState({
    temperature: 0,
    humidity: 0,
    pressure: 0,
    // Backend timestamps are seconds since epoch
    timestamp: Math.floor(Date.now() / 1000),
    encrypted: false,
  })
  const [connected, setConnected] = useState(false)
  const [history, setHistory] = useState([])
  const [loggedIn, setLoggedIn] = useState(false)
  const [activeView, setActiveView] = useState('guest') // 'guest' | 'secure'
  const [username, setUsername] = useState('')
  const [password, setPassword] = useState('')
	  const [loginError, setLoginError] = useState('')
	  const [showLoginModal, setShowLoginModal] = useState(false)
	  // Where the latest data is coming from: 'none' | 'mqtt' | 'http'
	  const [dataSource, setDataSource] = useState('none')
	  // Control whether HTTP polling is enabled (fallback). Default is MQTT-only.
	  const [httpPollingEnabled, setHttpPollingEnabled] = useState(false)

			  useEffect(() => {
			    let isMounted = true
			    let client = null
		
		    // Use the mqtt browser client; works in the browser via WebSocket.
		    if (!mqtt || typeof mqtt.connect !== 'function') {
		      console.error('MQTT library did not provide a connect function')
		      return () => {}
		    }
		
		    client = mqtt.connect(MQTT_URL, {
		      reconnectPeriod: 2000,
		      username: MQTT_USERNAME,
		      password: MQTT_PASSWORD,
		    })
	
	    client.on('connect', () => {
	      if (!isMounted) return
	      console.log('✓ MQTT WebSocket connected to:', MQTT_URL)
	      console.log('  Subscribing to topic:', MQTT_TOPIC)
	      setConnected(true)
	      setDataSource('mqtt')
	      client.subscribe(MQTT_TOPIC, (err) => {
	        if (err) {
	          console.error('Failed to subscribe to MQTT topic:', err)
	        } else {
	          console.log('✓ Successfully subscribed to:', MQTT_TOPIC)
	        }
	      })
	    })

	    client.on('close', () => {
	      if (!isMounted) return
	      console.log('MQTT WebSocket closed')
	      setConnected(false)
	      setDataSource('none')
	    })

	    client.on('error', (err) => {
	      console.error('MQTT client error:', err)
	    })

	    client.on('message', (topic, message) => {
	      if (!isMounted) return
	      console.log('📩 MQTT message received:', topic, message.toString())
	      try {
	        const data = JSON.parse(message.toString())
	
	        const nextSensorData = {
	          temperature: data.temperature,
	          humidity: data.humidity,
	          pressure: data.pressure,
	          timestamp: data.timestamp,
	          encrypted: data.encrypted === true,
	        }
	
	        setSensorData(nextSensorData)
	
	        // For charting, always try to use a numeric temperature value.
	        let numericTemperature = null
	        if (typeof nextSensorData.temperature === 'number') {
	          numericTemperature = nextSensorData.temperature
	        } else if (nextSensorData.encrypted && typeof nextSensorData.temperature === 'string') {
	          numericTemperature = decryptTemperature(nextSensorData.temperature)
	        }
	
	        if (typeof numericTemperature === 'number' && !Number.isNaN(numericTemperature)) {
	          // Secure view can see full numeric temperature; guest view should
	          // see temperatures capped at 25°C (plateau) when the real value is higher.
	          const publicTemperature = numericTemperature <= 25 ? numericTemperature : 25
	
	          setHistory((prev) => {
	            const newHistory = [
	              ...prev,
	              {
	                ...nextSensorData,
	                temperature: numericTemperature,
	                publicTemperature,
	                time: new Date(nextSensorData.timestamp * 1000).toLocaleTimeString(),
	              },
	            ]
	            return newHistory.slice(-20)
	          })
	        }
	      } catch (err) {
	        console.error('Error handling MQTT message:', err)
	      }
	    })
	
	    // Cleanup on unmount
	    return () => {
	      isMounted = false
	      if (client) {
	        try {
	          client.end(true)
	        } catch (err) {
	          console.error('Error closing MQTT client:', err)
	        }
	      }
	    }
	  }, [])

		  // Fallback: poll the HTTP API so the dashboard still shows live data
		  // even if MQTT/WebSockets are not working. When MQTT connects
		  // successfully, it will update more frequently, but we keep polling
		  // as a backup. This can be toggled from the UI via httpPollingEnabled.
		  useEffect(() => {
		    if (!httpPollingEnabled) {
		      return undefined
		    }

		    let isMounted = true
		    let intervalId = null
		
		    async function fetchSensorData() {
	      try {
	        const response = await fetch(`${SERVER_URL}/api/sensor`)
	        if (!response.ok) {
	          throw new Error(`HTTP ${response.status}`)
	        }

	        const data = await response.json()
	        if (!isMounted) return

	        const nextSensorData = {
	          temperature: data.temperature,
	          humidity: data.humidity,
	          pressure: data.pressure,
	          timestamp: data.timestamp,
	          encrypted: data.encrypted === true,
	        }

	        setSensorData(nextSensorData)
	        setConnected(true)
	        // Only mark HTTP as the source if MQTT has not already connected.
	        setDataSource((prev) => (prev === 'mqtt' ? prev : 'http'))

	        let numericTemperature = null
	        if (typeof nextSensorData.temperature === 'number') {
	          numericTemperature = nextSensorData.temperature
	        } else if (nextSensorData.encrypted && typeof nextSensorData.temperature === 'string') {
	          numericTemperature = decryptTemperature(nextSensorData.temperature)
	        }

	        if (typeof numericTemperature === 'number' && !Number.isNaN(numericTemperature)) {
	          const publicTemperature = numericTemperature <= 25 ? numericTemperature : 25
	
	          setHistory((prev) => {
	            const newHistory = [
	              ...prev,
	              {
	                ...nextSensorData,
	                temperature: numericTemperature,
	                publicTemperature,
	                time: new Date(nextSensorData.timestamp * 1000).toLocaleTimeString(),
	              },
	            ]
	            return newHistory.slice(-20)
	          })
	        }
	      } catch (err) {
	        console.error('Error fetching sensor data via HTTP:', err)
	        // Do not force connected=false here; MQTT might still be working.
	      }
		    }
		
		    // Poll the HTTP API; MQTT updates will take precedence when
		    // available, but this keeps data flowing even if MQTT is down.
		    fetchSensorData()
		    intervalId = setInterval(fetchSensorData, 2000)
		
		    return () => {
		      isMounted = false
		      if (intervalId) {
		        clearInterval(intervalId)
		      }
		    }
		  }, [httpPollingEnabled])

  const handleLogin = (event) => {
    event.preventDefault()

    if (username === 'jomol' && password === '123456') {
      setLoggedIn(true)
      setLoginError('')
	      setActiveView('secure')
	      setShowLoginModal(false)
    } else {
      setLoggedIn(false)
      setLoginError('Invalid username or password')
    }
  }

  const handleLogout = () => {
    setLoggedIn(false)
    setActiveView('guest')
    setUsername('')
    setPassword('')
	    setLoginError('')
	    setShowLoginModal(false)
  }

  const renderGuestView = () => (
    <>
      <div className="cards-grid">
        <SensorCard
          title="Temperature"
          value={sensorData.temperature}
          encrypted={sensorData.encrypted}
          unit="°C"
          icon={<TemperatureIcon />}
          color="#ff6b6b"
        />
        <SensorCard
          title="Humidity"
          value={sensorData.humidity}
          unit="%"
          icon={<HumidityIcon />}
          color="#4ecdc4"
        />
        <SensorCard
          title="Pressure"
          value={sensorData.pressure}
          unit="hPa"
          icon={<PressureIcon />}
          color="#95e1d3"
        />
      </div>

      <div className="charts-section">
        <Chart
          data={history}
	          dataKey="publicTemperature"
          title="Temperature History"
          color="#ff6b6b"
          unit="°C"
        />
        <Chart
          data={history}
          dataKey="humidity"
          title="Humidity History"
          color="#4ecdc4"
          unit="%"
        />
        <Chart
          data={history}
          dataKey="pressure"
          title="Pressure History"
          color="#95e1d3"
          unit="hPa"
        />
      </div>
    </>
  )

  const renderSecureView = () => {
    const decryptedTemp =
      sensorData.encrypted && typeof sensorData.temperature === 'string'
        ? decryptTemperature(sensorData.temperature)
        : sensorData.temperature

    return (
      <>
        <div className="cards-grid">
          <SensorCard
            title="Temperature (Secure)"
            value={decryptedTemp}
            encrypted={false}
            unit="°C"
            icon={<TemperatureIcon />}
            color="#ff6b6b"
          />
          <SensorCard
            title="Humidity"
            value={sensorData.humidity}
            unit="%"
            icon={<HumidityIcon />}
            color="#4ecdc4"
          />
          <SensorCard
            title="Pressure"
            value={sensorData.pressure}
            unit="hPa"
            icon={<PressureIcon />}
            color="#95e1d3"
          />
        </div>

        <div className="charts-section">
          <Chart
            data={history}
            dataKey="temperature"
            title="Temperature History"
            color="#ff6b6b"
            unit="°C"
          />
          <Chart
            data={history}
            dataKey="humidity"
            title="Humidity History"
            color="#4ecdc4"
            unit="%"
          />
          <Chart
            data={history}
            dataKey="pressure"
            title="Pressure History"
            color="#95e1d3"
            unit="hPa"
          />
        </div>
      </>
    )
  }

  return (
    <div className="app">
      <div className="container">
	        <header className="header">
	          <div className="header-main">
	            <h1>Environment Sensor</h1>
	            <p className="header-subtitle">BME280 telemetry · live atmospheric feed</p>
	          </div>
	          <div className={`status ${connected ? 'connected' : 'disconnected'}`}>
	            <span className="status-dot" />
	            {connected
	              ? dataSource === 'mqtt'
	                ? 'Connected · MQTT'
	                : 'Connected · HTTP API'
	              : 'Disconnected'}
	          </div>
	        </header>

	        <div className="auth-bar">
	          {loggedIn ? (
	            <div className="auth-status">
	              <span>Secure access: jomol</span>
	              <button type="button" onClick={handleLogout}>
	                Logout
	              </button>
	            </div>
	          ) : (
	            <div className="auth-status">
	              <span>Secure access: guest</span>
	              <button
	                type="button"
	                className="text-button"
	                onClick={() => {
	                  setShowLoginModal(true)
	                  setLoginError('')
	                }}
	              >
	                Login
	              </button>
	            </div>
	          )}
	        </div>
		
		        <div className="view-switcher">
		          <button
		            type="button"
		            className={!httpPollingEnabled ? 'active' : ''}
		            onClick={() => setHttpPollingEnabled(false)}
		          >
		            MQTT only
		          </button>
		          <button
		            type="button"
		            className={httpPollingEnabled ? 'active' : ''}
		            onClick={() => setHttpPollingEnabled(true)}
		          >
		            MQTT + HTTP
		          </button>
		        </div>

        <div className="view-switcher">
          <button
            type="button"
            className={activeView === 'guest' ? 'active' : ''}
            onClick={() => setActiveView('guest')}
          >
            Guest Page
          </button>
          <button
            type="button"
            className={activeView === 'secure' ? 'active' : ''}
            onClick={() => {
              if (loggedIn) {
                setActiveView('secure')
              } else {
	                setShowLoginModal(true)
	                setLoginError('')
              }
            }}
          >
            Secure Page
          </button>
        </div>

        {activeView === 'guest' && renderGuestView()}
        {activeView === 'secure' && (loggedIn ? renderSecureView() : renderGuestView())}

	        {showLoginModal && !loggedIn && (
	          <div
	            className="login-modal-backdrop"
	            onClick={() => {
	              setShowLoginModal(false)
	              setLoginError('')
	            }}
	          >
	            <div
	              className="login-modal"
	              onClick={(event) => {
	                event.stopPropagation()
	              }}
	            >
	              <h2>Secure Access</h2>
	              <p className="login-subtitle">Log in to view decrypted temperatures.</p>
	              <form className="login-form" onSubmit={handleLogin}>
	                <input
	                  type="text"
	                  placeholder="Username"
	                  value={username}
	                  onChange={(e) => setUsername(e.target.value)}
	                  className="login-input"
	                />
	                <input
	                  type="password"
	                  placeholder="Password"
	                  value={password}
	                  onChange={(e) => setPassword(e.target.value)}
	                  className="login-input"
	                />
	                {loginError && <span className="login-error">{loginError}</span>}
	                <div className="login-modal-actions">
	                  <button
	                    type="button"
	                    className="login-secondary-button"
	                    onClick={() => {
	                      setShowLoginModal(false)
	                      setLoginError('')
	                    }}
	                  >
	                    Cancel
	                  </button>
	                  <button type="submit" className="login-button">
	                    Login
	                  </button>
	                </div>
	              </form>
	            </div>
	          </div>
	        )}

        <footer className="footer">
          <p className="footer-meta">Last update · {new Date(sensorData.timestamp * 1000).toLocaleString()}</p>
          <p className="footer-meta">Server link · {SERVER_URL}</p>
          <p className="footer-meta">MQTT link · {MQTT_URL}</p>
          <p className="footer-credit">Made with ❤️ by Jomol</p>
        </footer>
      </div>
    </div>
  )
}

export default App
