// The elapsed time of a track or a game, like “3:07” or “74:00”.
export const minutesAndSeconds = seconds => `${Math.floor(seconds / 60)}:${String(Math.floor(seconds % 60)).padStart(2, '0')}`;

// A tape counter or transfer time, like “1:03:07”.
export const hoursMinutesAndSeconds = seconds => `${Math.floor(seconds / 3600)}:${minutesAndSeconds(seconds % 3600).padStart(5, '0')}`;

// The clocks of the toys run in minutes from midnight, sometimes into the next day.
export const timeOfDay = minutes => `${String(Math.floor(minutes / 60) % 24).padStart(2, '0')}:${String(Math.floor(minutes % 60)).padStart(2, '0')}`;
