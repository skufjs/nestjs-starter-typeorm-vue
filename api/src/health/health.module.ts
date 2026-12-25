import { BullModule } from '@nestjs/bullmq';
import { Module } from '@nestjs/common';
import { TerminusModule } from '@nestjs/terminus';
import { HealthController } from './health.controller.js';

@Module({
  imports: [TerminusModule, BullModule.registerQueue({ name: 'default' })],
  controllers: [HealthController],
})
export class HealthModule {}
